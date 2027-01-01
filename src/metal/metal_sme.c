// Apple Silicon ARMv9 SME2 (M4/M5) & Accelerate AMX (M1-M3 fallback) Heterogeneous GEMM Co-Processor.
// L2-resident 8-strip ring buffer (<= 4.5 MB, ZERO DRAM write/read for unpacked FP16 weights!),
// 1-shot GCD producer block per forward pass (ZERO persistent spinning threads, ZERO XNU drift,
// abort-safe shutdown), vectorized NEON 4x4 vtrn weight unpacker + 4x-unrolled SME2 FMOPA f16->f32
// consumer (M4/M5) or Accelerate cblas_sgemm AMX consumer (M1-M3 fallback, or BLINK_FORCE_AMX=1).
#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>
#include <stdatomic.h>
#include <unistd.h>
#include <pthread/qos.h>
#include <sys/sysctl.h>

#if defined(__aarch64__) && defined(__APPLE__)
#define ACCELERATE_NEW_LAPACK 1
#include <Accelerate/Accelerate.h>
#include <arm_neon.h>
#include <arm_sme.h>
#include <dispatch/dispatch.h>

#define SME_RING_SLOTS 8u
#define SME_RING_MASK  7u
#define SME_MAX_JOBS   512u

typedef struct {
    const uint8_t *w_ptr;
    size_t row_bytes;
    uint32_t ggml_type;
    uint32_t n_in;
    uint32_t n_out_cpu;
} BmSmeUnpackJob;

static int g_sme_checked = 0;
// 0 = unavailable, 1 = native SME2 (M4+), 2 = Accelerate cblas_sgemm AMX fallback (M1-M3)
static int g_sme_avail = 0;
static int g_qos_set = 0;

uint32_t bm_sme_available(void) {
    if (!g_sme_checked) {
        const char *force_amx = getenv("BLINK_FORCE_AMX");
        if (force_amx && force_amx[0] == '1') {
            g_sme_avail = 2;
        } else {
            int val = 0;
            size_t sz = sizeof(val);
            if (sysctlbyname("hw.optional.arm.FEAT_SME", &val, &sz, NULL, 0) == 0 && val == 1) {
                g_sme_avail = 1;
            } else {
                // Non-SME2 Apple Silicon (M1 / M2 / M3): fall back to Accelerate AMX cblas_sgemm.
                g_sme_avail = 2;
            }
        }
        g_sme_checked = 1;
    }
    return (uint32_t)g_sme_avail;
}

static __fp16 *g_ring_buf = NULL;
static size_t  g_ring_cap = 0;
static size_t  g_slot_elems = 0;
static _Atomic uint64_t g_ring_prod __attribute__((aligned(128))) = 0;
static _Atomic uint64_t g_ring_cons __attribute__((aligned(128))) = 0;
static _Atomic int g_ring_abort __attribute__((aligned(128))) = 0;
static dispatch_group_t g_prod_grp = NULL;
static BmSmeUnpackJob g_unpack_jobs[SME_MAX_JOBS];

// Reusable aligned FP32 scratch buffers for Accelerate AMX cblas_sgemm fallback
static float *g_amx_a_buf = NULL;
static size_t g_amx_a_cap = 0;
static float *g_amx_b_buf = NULL;
static size_t g_amx_b_cap = 0;
static const __fp16 *g_amx_last_xp = NULL;
static int g_amx_last_m = 0;
static int g_amx_last_k = 0;

static __fp16 *sme_get_ring(size_t slot_elems) {
    size_t need = (size_t)SME_RING_SLOTS * slot_elems;
    if (need > g_ring_cap) {
        free(g_ring_buf);
        size_t bytes = (need * sizeof(__fp16) + 63) & ~(size_t)63;
        g_ring_buf = (__fp16 *)aligned_alloc(64, bytes);
        g_ring_cap = g_ring_buf ? need : 0;
    }
    g_slot_elems = slot_elems;
    return g_ring_buf;
}

static float *amx_ensure_buf(float **buf, size_t *cap, size_t need) {
    if (need > *cap) {
        free(*buf);
        size_t bytes = (need * sizeof(float) + 63) & ~(size_t)63;
        *buf = (float *)aligned_alloc(64, bytes);
        *cap = *buf ? need : 0;
    }
    return *buf;
}

// Helper: store 4 rows x 8 halfs (4 x uint32x4_t) transposed into dst[k2*16 + rg..rg+3] (contiguous 128-bit stores!)
static inline void store_4x4_u32_tr(uint32_t *dst, int rg, uint32x4_t r0, uint32x4_t r1, uint32x4_t r2, uint32x4_t r3) {
    const uint32x4_t t0 = vtrn1q_u32(r0, r1), t1 = vtrn2q_u32(r0, r1);
    const uint32x4_t t2 = vtrn1q_u32(r2, r3), t3 = vtrn2q_u32(r2, r3);
    vst1q_u32(dst + 0 * 16 + rg, vreinterpretq_u32_u64(vtrn1q_u64(vreinterpretq_u64_u32(t0), vreinterpretq_u64_u32(t2))));
    vst1q_u32(dst + 1 * 16 + rg, vreinterpretq_u32_u64(vtrn1q_u64(vreinterpretq_u64_u32(t1), vreinterpretq_u64_u32(t3))));
    vst1q_u32(dst + 2 * 16 + rg, vreinterpretq_u32_u64(vtrn2q_u64(vreinterpretq_u64_u32(t0), vreinterpretq_u64_u32(t2))));
    vst1q_u32(dst + 3 * 16 + rg, vreinterpretq_u32_u64(vtrn2q_u64(vreinterpretq_u64_u32(t1), vreinterpretq_u64_u32(t3))));
}

static inline void unpack_q4k_16rows_f16(const uint8_t *w_base, size_t row_bytes, int n_rem, int K, __fp16 *wp) {
    const int n_kb = K / 256;
    uint32_t *dst = (uint32_t *)wp;
    const uint8x16_t mask = vdupq_n_u8(0x0F);
    const uint32x4_t zero = vdupq_n_u32(0);

    for (int rg = 0; rg < 16; rg += 4) {
        const uint8_t *rows[4];
        for (int i = 0; i < 4; i++) {
            rows[i] = (rg + i < n_rem) ? (w_base + (size_t)(rg + i) * row_bytes) : NULL;
        }
        for (int kb = 0; kb < n_kb; kb++) {
            __fp16 dh[4] = {0}, mh[4] = {0};
            const uint8_t *sc[4] = {NULL}, *qs[4] = {NULL};
            for (int i = 0; i < 4; i++) {
                if (rows[i]) {
                    const uint8_t *b = rows[i] + (size_t)kb * 144;
                    memcpy(&dh[i], b, 2); memcpy(&mh[i], b + 2, 2);
                    sc[i] = b + 4; qs[i] = b + 16;
                }
            }
            for (int g = 0; g < 4; g++) {
                const uint32_t j0 = (uint32_t)(2 * g), j1 = (uint32_t)(2 * g + 1);
                float16x8_t vd0[4], vm0[4], vd1[4], vm1[4];
                for (int i = 0; i < 4; i++) {
                    if (sc[i]) {
                        const uint8_t *s = sc[i];
                        const uint32_t ls0 = j0 < 4 ? (s[j0] & 63u) : ((s[j0 + 4] & 15u) | ((s[j0 - 4] >> 6) << 4));
                        const uint32_t lm0 = j0 < 4 ? (s[j0 + 4] & 63u) : ((s[j0 + 4] >> 4) | ((s[j0] >> 6) << 4));
                        const uint32_t ls1 = j1 < 4 ? (s[j1] & 63u) : ((s[j1 + 4] & 15u) | ((s[j1 - 4] >> 6) << 4));
                        const uint32_t lm1 = j1 < 4 ? (s[j1 + 4] & 63u) : ((s[j1 + 4] >> 4) | ((s[j1] >> 6) << 4));
                        vd0[i] = vdupq_n_f16(dh[i] * (__fp16)ls0); vm0[i] = vdupq_n_f16(-mh[i] * (__fp16)lm0);
                        vd1[i] = vdupq_n_f16(dh[i] * (__fp16)ls1); vm1[i] = vdupq_n_f16(-mh[i] * (__fp16)lm1);
                    }
                }
                uint32_t *d_lo = dst + ((size_t)kb * 128 + (size_t)j0 * 16) * 16;
                uint32_t *d_hi = dst + ((size_t)kb * 128 + (size_t)j1 * 16) * 16;
                for (int h = 0; h < 2; h++) {
                    uint32x4_t ul0[4], ul1[4], uh0[4], uh1[4];
                    for (int i = 0; i < 4; i++) {
                        if (qs[i]) {
                            const uint8x16_t q = vld1q_u8(qs[i] + g * 32 + h * 16);
                            const uint8x16_t lo = vandq_u8(q, mask), hi = vshrq_n_u8(q, 4);
                            ul0[i] = vreinterpretq_u32_f16(vfmaq_f16(vm0[i], vcvtq_f16_u16(vmovl_u8(vget_low_u8(lo))), vd0[i]));
                            ul1[i] = vreinterpretq_u32_f16(vfmaq_f16(vm0[i], vcvtq_f16_u16(vmovl_u8(vget_high_u8(lo))), vd0[i]));
                            uh0[i] = vreinterpretq_u32_f16(vfmaq_f16(vm1[i], vcvtq_f16_u16(vmovl_u8(vget_low_u8(hi))), vd1[i]));
                            uh1[i] = vreinterpretq_u32_f16(vfmaq_f16(vm1[i], vcvtq_f16_u16(vmovl_u8(vget_high_u8(hi))), vd1[i]));
                        } else {
                            ul0[i] = ul1[i] = uh0[i] = uh1[i] = zero;
                        }
                    }
                    const size_t off = (size_t)(h * 8) * 16;
                    store_4x4_u32_tr(d_lo + off,          rg, ul0[0], ul0[1], ul0[2], ul0[3]);
                    store_4x4_u32_tr(d_lo + off + 4 * 16, rg, ul1[0], ul1[1], ul1[2], ul1[3]);
                    store_4x4_u32_tr(d_hi + off,          rg, uh0[0], uh0[1], uh0[2], uh0[3]);
                    store_4x4_u32_tr(d_hi + off + 4 * 16, rg, uh1[0], uh1[1], uh1[2], uh1[3]);
                }
            }
        }
    }
}

static inline void unpack_q6k_16rows_f16(const uint8_t *w_base, size_t row_bytes, int n_rem, int K, __fp16 *wp) {
    const int n_kb = K / 256;
    uint32_t *dst = (uint32_t *)wp;
    const uint8x16_t mask4 = vdupq_n_u8(0x0F), mask2 = vdupq_n_u8(0x03);
    const uint32x4_t zero = vdupq_n_u32(0);

    for (int rg = 0; rg < 16; rg += 4) {
        const uint8_t *rows[4];
        for (int i = 0; i < 4; i++) rows[i] = (rg + i < n_rem) ? (w_base + (size_t)(rg + i) * row_bytes) : NULL;
        for (int kb = 0; kb < n_kb; kb++) {
            const uint8_t *bs[4] = {NULL};
            __fp16 dh[4] = {0};
            for (int i = 0; i < 4; i++) {
                if (rows[i]) { bs[i] = rows[i] + (size_t)kb * 210; memcpy(&dh[i], bs[i] + 208, 2); }
            }
            for (int h = 0; h < 2; h++) {
                for (int s = 0; s < 4; s++) {
                    const int lshift = 4 * (s / 2), hshift = 2 * s;
                    for (int hp = 0; hp < 2; hp++) {
                        uint32x4_t u0[4], u1[4];
                        for (int i = 0; i < 4; i++) {
                            if (bs[i]) {
                                const int8_t *sc = (const int8_t *)(bs[i] + 192);
                                const __fp16 d = dh[i] * (__fp16)sc[8 * h + 2 * s + hp];
                                const float16x8_t vd = vdupq_n_f16(d), vm = vdupq_n_f16((__fp16)(-32.0f) * d);
                                const uint8x16_t lraw = vld1q_u8(bs[i] + 64 * h + 32 * (s & 1) + 16 * hp);
                                const uint8x16_t hraw = vld1q_u8(bs[i] + 128 + 32 * h + 16 * hp);
                                const uint8x16_t lo = vandq_u8(lshift ? vshrq_n_u8(lraw, 4) : lraw, mask4);
                                uint8x16_t hi = (hshift==0)?vandq_u8(hraw,mask2):(hshift==2)?vandq_u8(vshrq_n_u8(hraw,2),mask2):(hshift==4)?vandq_u8(vshrq_n_u8(hraw,4),mask2):vshrq_n_u8(hraw,6);
                                const uint8x16_t c = vorrq_u8(lo, vshlq_n_u8(hi, 4));
                                u0[i] = vreinterpretq_u32_f16(vfmaq_f16(vm, vcvtq_f16_u16(vmovl_u8(vget_low_u8(c))), vd));
                                u1[i] = vreinterpretq_u32_f16(vfmaq_f16(vm, vcvtq_f16_u16(vmovl_u8(vget_high_u8(c))), vd));
                            } else { u0[i] = u1[i] = zero; }
                        }
                        uint32_t *do_p = dst + ((size_t)kb * 128 + (size_t)h * 64 + (size_t)s * 16 + (size_t)hp * 8) * 16;
                        store_4x4_u32_tr(do_p,          rg, u0[0], u0[1], u0[2], u0[3]);
                        store_4x4_u32_tr(do_p + 4 * 16, rg, u1[0], u1[1], u1[2], u1[3]);
                    }
                }
            }
        }
    }
}

static inline void unpack_16rows_any(const uint8_t *w_base, size_t row_bytes, uint32_t ggml_type, int n_rem, int K, __fp16 *wp) {
    if (ggml_type == 12u) unpack_q4k_16rows_f16(w_base, row_bytes, n_rem, K, wp);
    else if (ggml_type == 14u) unpack_q6k_16rows_f16(w_base, row_bytes, n_rem, K, wp);
    else if (ggml_type == 8u) {
        const int n_b = K / 32; uint32_t *dst = (uint32_t *)wp;
        for (int r = 0; r < 16; r++) {
            if (r < n_rem) {
                const uint8_t *row = w_base + (size_t)r * row_bytes;
                for (int blk = 0; blk < n_b; blk++) {
                    const uint8_t *b = row + (size_t)blk * 34; __fp16 dh; memcpy(&dh, b, 2);
                    const float16x8_t vd = vdupq_n_f16(dh); const int8_t *q = (const int8_t *)(b + 2);
                    uint32_t *do_p = dst + (size_t)blk * 16 * 16 + r;
                    for (int h = 0; h < 2; h++) {
                        const int8x16_t qv = vld1q_s8(q + h * 16);
                        const uint32x4_t u0 = vreinterpretq_u32_f16(vmulq_f16(vcvtq_f16_s16(vmovl_s8(vget_low_s8(qv))), vd));
                        const uint32x4_t u1 = vreinterpretq_u32_f16(vmulq_f16(vcvtq_f16_s16(vmovl_s8(vget_high_s8(qv))), vd));
                        const int off = h * 8;
                        do_p[(off+0)*16]=vgetq_lane_u32(u0,0); do_p[(off+1)*16]=vgetq_lane_u32(u0,1); do_p[(off+2)*16]=vgetq_lane_u32(u0,2); do_p[(off+3)*16]=vgetq_lane_u32(u0,3);
                        do_p[(off+4)*16]=vgetq_lane_u32(u1,0); do_p[(off+5)*16]=vgetq_lane_u32(u1,1); do_p[(off+6)*16]=vgetq_lane_u32(u1,2); do_p[(off+7)*16]=vgetq_lane_u32(u1,3);
                    }
                }
            } else { for (int k2 = 0; k2 < K / 2; k2++) dst[(size_t)k2 * 16 + r] = 0; }
        }
    } else if (ggml_type == 1u) {
        uint32_t *dst = (uint32_t *)wp;
        for (int r = 0; r < 16; r++) {
            if (r < n_rem) { const uint32_t *src = (const uint32_t *)(w_base + (size_t)r * row_bytes); for (int k2 = 0; k2 < K/2; k2++) dst[(size_t)k2*16+r] = src[k2]; }
            else { for (int k2 = 0; k2 < K/2; k2++) dst[(size_t)k2*16+r] = 0; }
        }
    }
}

// Unpack a 16-row SME2-layout FP16 panel `[k2][16]` (half2) into row-major FP32 `dst[n_rows x K]`.
static inline void unpack_panel16_to_rowmajor_f32(const __fp16 *panel, int n_rows, int K, float *dst) {
    const int k2_n = K / 2;
    for (int k2 = 0; k2 < k2_n; k2++) {
        const __fp16 *src = panel + (size_t)k2 * 32;
        const int k0 = k2 * 2;
        for (int r = 0; r < n_rows; r++) {
            float *row = dst + (size_t)r * (size_t)K + k0;
            row[0] = (float)src[2 * r + 0];
            row[1] = (float)src[2 * r + 1];
        }
    }
}

// Accelerate cblas_sgemm AMX fallback for non-SME2 Apple Silicon (M1 / M2 / M3).
// Consumes the exact same 8-slot L2 FP16 ring buffer and writes identical FP32 results.
// Returns 0 on success, -1 on scratch allocation failure (signaling producer abort).
static int amx_sgemm_ring_job(
    const __fp16 *Xp, const __fp16 *ring_buf, size_t slot_elems,
    _Atomic uint64_t *ring_prod, _Atomic uint64_t *ring_cons, uint64_t base_idx,
    float *C, int M, int y_stride, int col_off, int n_out_cpu, int K, uint32_t reuse_xp)
{
    float *A = amx_ensure_buf(&g_amx_a_buf, &g_amx_a_cap, (size_t)M * (size_t)K);
    float *B = amx_ensure_buf(&g_amx_b_buf, &g_amx_b_cap, (size_t)32 * (size_t)K);
    if (!A || !B) {
        atomic_store_explicit(&g_ring_abort, 1, memory_order_release);
        return -1;
    }

    // Only reuse cached A across chained jobs (reuse_xp != 0) where GPU did not overwrite off_xp!
    if (!reuse_xp || Xp != g_amx_last_xp || M != g_amx_last_m || K != g_amx_last_k) {
        const int mb_n = (M + 15) / 16;
        for (int mb = 0; mb < mb_n; mb++) {
            const int r_lim = (mb * 16 + 16 <= M) ? 16 : (M - mb * 16);
            unpack_panel16_to_rowmajor_f32(
                Xp + (size_t)mb * (size_t)K * 16, r_lim, K, A + (size_t)(mb * 16) * (size_t)K);
        }
        g_amx_last_xp = Xp;
        g_amx_last_m = M;
        g_amx_last_k = K;
    }

    const int n_strips = (n_out_cpu + 31) / 32;
    for (int s = 0; s < n_strips; s++) {
        const uint64_t idx = base_idx + (uint64_t)s;
        while (atomic_load_explicit(ring_prod, memory_order_acquire) <= idx) {
            __asm__ volatile("yield");
        }
        const int n0 = s * 32;
        const int n_rem = n_out_cpu - n0;
        const int n_strip = n_rem < 32 ? n_rem : 32;
        const int r0 = n_strip < 16 ? n_strip : 16;
        const int r1 = n_strip > 16 ? (n_strip - 16) : 0;

        const __fp16 *wb0 = ring_buf + (size_t)(idx & SME_RING_MASK) * slot_elems;
        const __fp16 *wb1 = wb0 + (size_t)16 * (size_t)K;

        unpack_panel16_to_rowmajor_f32(wb0, r0, K, B);
        if (r1 > 0) {
            unpack_panel16_to_rowmajor_f32(wb1, r1, K, B + (size_t)16 * (size_t)K);
        }
        atomic_store_explicit(ring_cons, idx + 1, memory_order_release);

        cblas_sgemm(
            CblasRowMajor, CblasNoTrans, CblasTrans,
            M, n_strip, K,
            1.0f, A, K,
            B, K,
            0.0f, C + (size_t)col_off + (size_t)n0, y_stride);
    }
    return 0;
}

__attribute__((target("+sme")))
__arm_locally_streaming __arm_new("za")
static void sme_fmopa_f16_ring_job(
    const __fp16 *Xp, const __fp16 *ring_buf, size_t slot_elems,
    _Atomic uint64_t *ring_prod, _Atomic uint64_t *ring_cons, uint64_t base_idx,
    float *C, int M, int y_stride, int col_off, int n_out_cpu, int K)
{
    const svbool_t pg16 = svptrue_b16();
    const int mb_n = (M + 15) / 16;
    const int k2_n = K / 2;
    const int n_strips = (n_out_cpu + 31) / 32;

    for (int s = 0; s < n_strips; s++) {
        const uint64_t idx = base_idx + (uint64_t)s;
        while (atomic_load_explicit(ring_prod, memory_order_acquire) <= idx) {
            __asm__ volatile("yield");
        }
        const int n0 = s * 32;
        const int n_rem = n_out_cpu - n0;
        const svbool_t pg_c0 = svwhilelt_b32(0, n_rem);
        const svbool_t pg_c1 = svwhilelt_b32(16, n_rem);
        const int has_c1 = n_rem > 16;
        const __fp16 *wb0 = ring_buf + (size_t)(idx & SME_RING_MASK) * slot_elems;
        const __fp16 *wb1 = wb0 + (size_t)16 * (size_t)K;

        const int mb_even = mb_n & ~1;
        for (int mb = 0; mb < mb_even; mb += 2) {
            const __fp16 *a0p = Xp + (size_t)mb * (size_t)K * 16;
            const __fp16 *a1p = Xp + (size_t)(mb + 1) * (size_t)K * 16;
            svzero_za();
            for (int k2 = 0; k2 < k2_n; k2 += 4) {
                #define SME_STEP(o) do { \
                    const svfloat16_t a0 = svld1_f16(pg16, a0p + (size_t)(k2 + (o)) * 32); \
                    const svfloat16_t a1 = svld1_f16(pg16, a1p + (size_t)(k2 + (o)) * 32); \
                    const svfloat16_t b0 = svld1_f16(pg16, wb0 + (size_t)(k2 + (o)) * 32); \
                    const svfloat16_t b1 = svld1_f16(pg16, wb1 + (size_t)(k2 + (o)) * 32); \
                    svmopa_za32_f16_m(0, pg16, pg16, a0, b0); \
                    svmopa_za32_f16_m(1, pg16, pg16, a0, b1); \
                    svmopa_za32_f16_m(2, pg16, pg16, a1, b0); \
                    svmopa_za32_f16_m(3, pg16, pg16, a1, b1); \
                } while (0)
                SME_STEP(0); SME_STEP(1); SME_STEP(2); SME_STEP(3);
                #undef SME_STEP
            }
            const int r0_lim = (mb * 16 + 16 <= M) ? 16 : (M - mb * 16);
            for (int r = 0; r < r0_lim; r++) {
                float *row = C + (size_t)(mb * 16 + r) * (size_t)y_stride + col_off + n0;
                svst1_hor_za32(0, r, pg_c0, row);
                if (has_c1) svst1_hor_za32(1, r, pg_c1, row + 16);
            }
            const int r1_lim = ((mb + 1) * 16 + 16 <= M) ? 16 : (M - (mb + 1) * 16);
            for (int r = 0; r < r1_lim; r++) {
                float *row = C + (size_t)((mb + 1) * 16 + r) * (size_t)y_stride + col_off + n0;
                svst1_hor_za32(2, r, pg_c0, row);
                if (has_c1) svst1_hor_za32(3, r, pg_c1, row + 16);
            }
        }
        if (mb_even < mb_n) {
            const int mb = mb_even;
            const __fp16 *a0p = Xp + (size_t)mb * (size_t)K * 16;
            svzero_za();
            for (int k2 = 0; k2 < k2_n; k2 += 4) {
                #define SME_STEP1(o) do { \
                    const svfloat16_t a0 = svld1_f16(pg16, a0p + (size_t)(k2 + (o)) * 32); \
                    const svfloat16_t b0 = svld1_f16(pg16, wb0 + (size_t)(k2 + (o)) * 32); \
                    const svfloat16_t b1 = svld1_f16(pg16, wb1 + (size_t)(k2 + (o)) * 32); \
                    svmopa_za32_f16_m(0, pg16, pg16, a0, b0); \
                    svmopa_za32_f16_m(1, pg16, pg16, a0, b1); \
                } while (0)
                SME_STEP1(0); SME_STEP1(1); SME_STEP1(2); SME_STEP1(3);
                #undef SME_STEP1
            }
            const int r0_lim = M - mb * 16;
            for (int r = 0; r < r0_lim; r++) {
                float *row = C + (size_t)(mb * 16 + r) * (size_t)y_stride + col_off + n0;
                svst1_hor_za32(0, r, pg_c0, row);
                if (has_c1) svst1_hor_za32(1, r, pg_c1, row + 16);
            }
        }
        atomic_store_explicit(ring_cons, idx + 1, memory_order_release);
    }
}

void bm_sme_batch_start(
    uint32_t n_jobs,
    const uint8_t *const *w_ptrs, const size_t *row_bytes,
    const uint32_t *ggml_types, const uint32_t *n_ins, const uint32_t *n_out_cpus)
{
    if (n_jobs == 0 || n_jobs > SME_MAX_JOBS) return;
    if (!g_qos_set) {
        pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0);
        g_qos_set = 1;
    }
    if (!g_prod_grp) g_prod_grp = dispatch_group_create();
    g_amx_last_xp = NULL;

    uint32_t max_k = 0;
    for (uint32_t i = 0; i < n_jobs; i++) {
        g_unpack_jobs[i].w_ptr = w_ptrs[i];
        g_unpack_jobs[i].row_bytes = row_bytes[i];
        g_unpack_jobs[i].ggml_type = ggml_types[i];
        g_unpack_jobs[i].n_in = n_ins[i];
        g_unpack_jobs[i].n_out_cpu = n_out_cpus[i];
        if (n_ins[i] > max_k) max_k = n_ins[i];
    }
    __fp16 *ring = sme_get_ring((size_t)32 * (size_t)max_k);
    if (!ring) {
        atomic_store_explicit(&g_ring_abort, 1, memory_order_release);
        return;
    }
    const size_t slot_elems = g_slot_elems;
    atomic_store_explicit(&g_ring_prod, 0, memory_order_relaxed);
    atomic_store_explicit(&g_ring_cons, 0, memory_order_relaxed);
    atomic_store_explicit(&g_ring_abort, 0, memory_order_relaxed);

    dispatch_queue_t q = dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0);
    dispatch_group_async(g_prod_grp, q, ^{
        uint64_t prod = 0;
        for (uint32_t i = 0; i < n_jobs; i++) {
            const BmSmeUnpackJob j = g_unpack_jobs[i];
            const int n_strips = ((int)j.n_out_cpu + 31) / 32;
            for (int s = 0; s < n_strips; s++) {
                while (prod - atomic_load_explicit(&g_ring_cons, memory_order_acquire) >= SME_RING_SLOTS) {
                    if (__builtin_expect(atomic_load_explicit(&g_ring_abort, memory_order_relaxed) != 0, 0)) {
                        return;
                    }
                    usleep(20);
                }
                const int n0 = s * 32;
                const int n_rem = (int)j.n_out_cpu - n0;
                __fp16 *base = ring + (size_t)(prod & SME_RING_MASK) * slot_elems;
                unpack_16rows_any(j.w_ptr + (size_t)n0 * j.row_bytes, j.row_bytes, j.ggml_type, n_rem, (int)j.n_in, base);
                unpack_16rows_any(j.w_ptr + (size_t)(n0 + 16) * j.row_bytes, j.row_bytes, j.ggml_type, n_rem - 16, (int)j.n_in, base + (size_t)16 * (size_t)j.n_in);
                prod++;
                atomic_store_explicit(&g_ring_prod, prod, memory_order_release);
            }
        }
    });
}

uint64_t bm_sme_run_job_ring(
    uint64_t base_strip_idx,
    const __fp16 *xp_half, float *y_f32,
    uint32_t n_rows, uint32_t n_in, uint32_t n_out_cpu,
    uint32_t y_col_off, uint32_t y_stride, uint32_t reuse_xp)
{
    const uint64_t n_strips = (uint64_t)((n_out_cpu + 31u) / 32u);
    if (n_out_cpu == 0 || n_rows == 0) return base_strip_idx + n_strips;
    if (!g_ring_buf) {
        atomic_store_explicit(&g_ring_abort, 1, memory_order_release);
        return UINT64_MAX;
    }
    if (bm_sme_available() == 1u) {
        sme_fmopa_f16_ring_job(
            xp_half, g_ring_buf, g_slot_elems, &g_ring_prod, &g_ring_cons, base_strip_idx,
            y_f32, (int)n_rows, (int)y_stride, (int)y_col_off, (int)n_out_cpu, (int)n_in);
    } else {
        if (amx_sgemm_ring_job(
                xp_half, g_ring_buf, g_slot_elems, &g_ring_prod, &g_ring_cons, base_strip_idx,
                y_f32, (int)n_rows, (int)y_stride, (int)y_col_off, (int)n_out_cpu, (int)n_in, reuse_xp) != 0) {
            return UINT64_MAX;
        }
    }
    return base_strip_idx + n_strips;
}

void bm_sme_batch_end(void) {
    atomic_store_explicit(&g_ring_abort, 1, memory_order_release);
    if (g_prod_grp) {
        dispatch_group_wait(g_prod_grp, DISPATCH_TIME_FOREVER);
    }
    g_amx_last_xp = NULL;
}

#else
uint32_t bm_sme_available(void) { return 0; }
void bm_sme_batch_start(uint32_t n, const uint8_t *const *w, const size_t *rb, const uint32_t *t, const uint32_t *ni, const uint32_t *no) {
    (void)n;(void)w;(void)rb;(void)t;(void)ni;(void)no;
}
uint64_t bm_sme_run_job_ring(uint64_t b, const void *x, float *y, uint32_t m, uint32_t k, uint32_t n, uint32_t co, uint32_t ys, uint32_t rx) {
    (void)x;(void)y;(void)m;(void)k;(void)n;(void)co;(void)ys;(void)rx; return b;
}
void bm_sme_batch_end(void) {}
#endif
