#include <metal_stdlib>
using namespace metal;
struct MmParams {
uint n_in;
uint n_out;
uint n_rows;
uint row_bytes;
uint y_stride;
};
struct EmbedParams {
uint d_model;
uint n_rows;
uint row_bytes;
};
struct NormParams {
uint n_rows;
uint dim;
float eps;
uint row_offset;
};
struct DampedNormParams {
uint n_rows;
uint dim;
float eps;
uint row_offset;
float step;
uint copy_to_start;
};
struct AttnPackedParams {
uint max_len;
uint n_heads;
uint n_kv_heads;
uint head_dim;
uint is_causal;
float scale;
uint batch_size;
uint pref_len;
};
struct GatherParams {
uint n_rows;
uint dim;
};
struct AssembleParams {
uint total_rows;
uint prefix_len;
uint dim;
};
struct ElemParams {
uint n;
};
struct QkRopeQParams {
uint t_len;
uint n_heads;
uint head_dim;
uint rope_dim;
uint prev_pos;
float eps;
};
struct QkRopeKParams {
uint t_len;
uint n_kv_heads;
uint head_dim;
uint rope_dim;
uint prev_pos;
float eps;
};
struct CopyVParams {
uint n_elems;
uint dst_offset;
};
struct AttnParams {
uint t_len;
uint total_seq;
uint prev_pos;
uint n_heads;
uint n_kv_heads;
uint head_dim;
uint is_causal;
float scale;
};
static inline half pre_half_h(const device uchar *p) {
return *(const device half *)p;
}
static inline float pre_half(const device uchar *p) {
return float(*(const device half *)p);
}
static inline uint pre_u32(const device uchar *p) {
return as_type<uint>(ushort2(*(const device packed_ushort2 *)p));
}
constant uint K32_STRIDE = 40;
struct Dec16_Q6_K {
static inline void decode(const device uchar *row, uint k, uint hp, threadgroup half *wd) {
const device uchar *b = row + ulong(k / 256) * 210;
const uint kb = k % 256, h = kb / 128, s = (kb % 128) / 32;
const device uchar *lo = b + 64 * h + 32 * (s & 1) + 16 * hp;
const device uchar *hi = b + 128 + 32 * h + 16 * hp;
const uint lshift = 4 * (s / 2), hshift = 2 * s;
const device char *sc = (const device char *)(b + 192 + 8 * h + 2 * s);
const half d = pre_half_h(b + 208) * half(sc[hp]);
const half m = -half(32.0h) * d;
threadgroup half4 *wd4 = (threadgroup half4 *)wd;
for (uint u = 0; u < 4; u++) {
const uint c = ((pre_u32(lo + 4 * u) >> lshift) & 0x0F0F0F0Fu)
| (((pre_u32(hi + 4 * u) >> hshift) & 0x03030303u) << 4);
wd4[u] = fma(half4(as_type<uchar4>(c)), d, m);
}
}
};
struct Dec16_Q8_0 {
static inline void decode(const device uchar *row, uint k, uint hp, threadgroup half *wd) {
const device uchar *b = row + ulong(k / 32) * 34;
const half d = pre_half_h(b);
const device uchar *q = b + 2 + 16 * hp;
for (uint u = 0; u < 4; u++) {
*(threadgroup half4 *)(wd + 4 * u) = half4(as_type<char4>(pre_u32(q + 4 * u))) * d;
}
}
};
struct Dec16_Q4_0 {
static inline void decode(const device uchar *row, uint k, uint hp, threadgroup half *wd) {
const device uchar *b = row + ulong(k / 32) * 18;
const half d = pre_half_h(b);
const uint shift = 4 * hp;
const device uchar *q = b + 2;
for (uint u = 0; u < 4; u++) {
*(threadgroup half4 *)(wd + 4 * u) = (half4(as_type<uchar4>((pre_u32(q + 4 * u) >> shift) & 0x0F0F0F0Fu)) - half(8.0h)) * d;
}
}
};
struct Dec16_F16 {
static inline void decode(const device uchar *row, uint k, uint hp, threadgroup half *wd) {
const device packed_half4 *p = (const device packed_half4 *)(row + 2 * ulong(k + 16 * hp));
for (uint u = 0; u < 4; u++) *(threadgroup half4 *)(wd + 4 * u) = half4(p[u]);
}
};
struct Dec16_BF16 {
static inline void decode(const device uchar *row, uint k, uint hp, threadgroup half *wd) {
const device packed_ushort4 *p = (const device packed_ushort4 *)(row + 2 * ulong(k + 16 * hp));
for (uint u = 0; u < 4; u++) *(threadgroup half4 *)(wd + 4 * u) = half4(as_type<float4>(uint4(ushort4(p[u])) << 16));
}
};
struct Dec16_F32 {
static inline void decode(const device uchar *row, uint k, uint hp, threadgroup half *wd) {
const device packed_float4 *p = (const device packed_float4 *)(row + 4 * ulong(k + 16 * hp));
for (uint u = 0; u < 4; u++) *(threadgroup half4 *)(wd + 4 * u) = half4(float4(p[u]));
}
};
#define MM_MMA_K32(AR) do { \
_Pragma("unroll") \
for (uint kk = 0; kk < 32; kk += 8) { \
simdgroup_half8x8 xa[AR], wb[4]; \
for (uint a = 0; a < (AR); a++) simdgroup_load(xa[a], smem.k.xs + (sr + 8 * a) * K32_STRIDE + kk, K32_STRIDE); \
for (uint c = 0; c < 4; c++)    simdgroup_load(wb[c], smem.k.ws + (so + 8 * c) * K32_STRIDE + kk, K32_STRIDE, ulong2(0, 0), true); \
for (uint a = 0; a < (AR); a++) for (uint c = 0; c < 4; c++) simdgroup_multiply_accumulate(acc[a][c], xa[a], wb[c], acc[a][c]); \
} \
} while (0)
#define MM_STORE_TILE(RM, AR) do { \
if (r0 + (RM) <= p.n_rows && o0 + 64 <= p.n_out) { \
for (uint a = 0; a < (AR); a++) \
for (uint c = 0; c < 4; c++) \
simdgroup_store(acc[a][c], y + ulong(r0 + sr + 8 * a) * p.y_stride + o0 + so + 8 * c, p.y_stride); \
} else { \
threadgroup float *sg_out = smem.sg_tmp + sg * 64; \
for (uint a = 0; a < (AR); a++) { \
for (uint c = 0; c < 4; c++) { \
simdgroup_store(acc[a][c], sg_out, 8); \
simdgroup_barrier(mem_flags::mem_threadgroup); \
for (uint idx = lane; idx < 64; idx += 32) { \
const uint rr = r0 + sr + 8 * a + (idx / 8), cc = o0 + so + 8 * c + (idx & 7); \
if (rr < p.n_rows && cc < p.n_out) y[ulong(rr) * p.y_stride + cc] = sg_out[idx]; \
} \
simdgroup_barrier(mem_flags::mem_threadgroup); \
} \
} \
} \
} while (0)
template <typename Q, uint RM>
[[max_total_threads_per_threadgroup(128)]]
kernel void mul_mm_h_k32(
const device uchar *w [[buffer(0)]], const device half *x [[buffer(1)]],
device float *y [[buffer(2)]], constant MmParams &p [[buffer(3)]],
uint2 tg [[threadgroup_position_in_grid]], uint tid [[thread_index_in_threadgroup]],
uint sg [[simdgroup_index_in_threadgroup]], uint lane [[thread_index_in_simdgroup]])
{
constexpr uint AR = RM / 16;
threadgroup union { struct { half xs[RM * K32_STRIDE]; half ws[64 * K32_STRIDE]; } k; float sg_tmp[4 * 64]; } smem;
const uint o0 = tg.x * 64, r0 = tg.y * RM, wo = tid / 2, hp = tid & 1;
const bool w_ok = (o0 + wo) < p.n_out;
const device uchar *wrow = w + ulong(w_ok ? (o0 + wo) : 0u) * p.row_bytes;
const uint sr = (RM / 2) * (sg / 2), so = 32 * (sg & 1), xr0 = tid / 4, xc = (tid & 3) * 8, xr1 = xr0 + 32;
const bool x0_ok = (r0 + xr0) < p.n_rows, x1_ok = (RM == 64) && ((r0 + xr1) < p.n_rows);
const device half *xp0 = x + ulong(x0_ok ? (r0 + xr0) : 0u) * p.n_in + xc;
const device half *xp1 = x + ulong(x1_ok ? (r0 + xr1) : 0u) * p.n_in + xc;
simdgroup_float8x8 acc[AR][4];
for (uint a = 0; a < AR; a++) for (uint c = 0; c < 4; c++) acc[a][c] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
for (uint k = 0; k < p.n_in; k += 32) {
threadgroup half4 *xd0 = (threadgroup half4 *)(smem.k.xs + xr0 * K32_STRIDE + xc);
if (x0_ok) { const device half4 *p0 = (const device half4 *)(xp0 + k); xd0[0] = p0[0]; xd0[1] = p0[1]; } else { xd0[0] = half4(0); xd0[1] = half4(0); }
if (RM == 64) {
threadgroup half4 *xd1 = (threadgroup half4 *)(smem.k.xs + xr1 * K32_STRIDE + xc);
if (x1_ok) { const device half4 *p1 = (const device half4 *)(xp1 + k); xd1[0] = p1[0]; xd1[1] = p1[1]; } else { xd1[0] = half4(0); xd1[1] = half4(0); }
}
threadgroup half *wd = smem.k.ws + wo * K32_STRIDE + hp * 16;
if (w_ok) Q::decode(wrow, k, hp, wd); else { for (uint u = 0; u < 4; u++) *(threadgroup half4 *)(wd + 4 * u) = half4(0); }
threadgroup_barrier(mem_flags::mem_threadgroup);
MM_MMA_K32(AR);
threadgroup_barrier(mem_flags::mem_threadgroup);
}
MM_STORE_TILE(RM, AR);
}
template <uint RM>
[[max_total_threads_per_threadgroup(128)]]
kernel void mm_h_q4_K_t(
const device uchar *w [[buffer(0)]], const device half *x [[buffer(1)]],
device float *y [[buffer(2)]], constant MmParams &p [[buffer(3)]],
uint2 tg [[threadgroup_position_in_grid]], uint tid [[thread_index_in_threadgroup]],
uint sg [[simdgroup_index_in_threadgroup]], uint lane [[thread_index_in_simdgroup]])
{
constexpr uint AR = RM / 16;
threadgroup union { struct { half xs[RM * K32_STRIDE]; half ws[64 * K32_STRIDE]; } k; float sg_tmp[4 * 64]; } smem;
const uint o0 = tg.x * 64, r0 = tg.y * RM, wo = tid / 2, hp = tid & 1;
const bool w_ok = (o0 + wo) < p.n_out;
const device uchar *wrow = w + ulong(w_ok ? (o0 + wo) : 0u) * p.row_bytes;
const uint sr = (RM / 2) * (sg / 2), so = 32 * (sg & 1), xr0 = tid / 4, xc = (tid & 3) * 8, xr1 = xr0 + 32;
const bool x0_ok = (r0 + xr0) < p.n_rows, x1_ok = (RM == 64) && ((r0 + xr1) < p.n_rows);
const device half *xp0 = x + ulong(x0_ok ? (r0 + xr0) : 0u) * p.n_in + xc;
const device half *xp1 = x + ulong(x1_ok ? (r0 + xr1) : 0u) * p.n_in + xc;
simdgroup_float8x8 acc[AR][4];
for (uint a = 0; a < AR; a++) for (uint c = 0; c < 4; c++) acc[a][c] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
const uint n_kb = p.n_in / 256;
for (uint kb = 0; kb < n_kb; kb++) {
const device uchar *b = wrow + ulong(kb) * 144;
const half hd = w_ok ? pre_half_h(b) : half(0), hm = w_ok ? -pre_half_h(b + 2) : half(0);
uint s0 = 0, s1 = 0, s2 = 0;
if (w_ok) { const uint3 sv = *(const device packed_uint3 *)(b + 4); s0 = sv.x; s1 = sv.y; s2 = sv.z; }
uchar ls[8], lm[8];
ls[0] = s0 & 63u; lm[0] = s1 & 63u;
ls[1] = (s0 >> 8) & 63u; lm[1] = (s1 >> 8) & 63u;
ls[2] = (s0 >> 16) & 63u; lm[2] = (s1 >> 16) & 63u;
ls[3] = (s0 >> 24) & 63u; lm[3] = (s1 >> 24) & 63u;
ls[4] = (s2 & 15u) | (((s0 >> 6) & 3u) << 4); lm[4] = ((s2 >> 4) & 15u) | (((s1 >> 6) & 3u) << 4);
ls[5] = ((s2 >> 8) & 15u) | (((s0 >> 14) & 3u) << 4); lm[5] = ((s2 >> 12) & 15u) | (((s1 >> 14) & 3u) << 4);
ls[6] = ((s2 >> 16) & 15u) | (((s0 >> 22) & 3u) << 4); lm[6] = ((s2 >> 20) & 15u) | (((s1 >> 22) & 3u) << 4);
ls[7] = ((s2 >> 24) & 15u) | (((s0 >> 30) & 3u) << 4); lm[7] = ((s2 >> 28) & 15u) | (((s1 >> 30) & 3u) << 4);
const device uchar *qs = b + 16 + 16 * hp;
#pragma unroll
for (uint g = 0; g < 4; g++) {
const uint4 qv = w_ok ? *(const device packed_uint4 *)(qs + 32 * g) : uint4(0);
#pragma unroll
for (uint p2 = 0; p2 < 2; p2++) {
const uint k = kb * 256 + g * 64 + p2 * 32, j = 2 * g + p2, shift = 4 * p2;
threadgroup half4 *xd0 = (threadgroup half4 *)(smem.k.xs + xr0 * K32_STRIDE + xc);
if (x0_ok) { const device half4 *p0 = (const device half4 *)(xp0 + k); xd0[0] = p0[0]; xd0[1] = p0[1]; } else { xd0[0] = half4(0); xd0[1] = half4(0); }
if (RM == 64) {
threadgroup half4 *xd1 = (threadgroup half4 *)(smem.k.xs + xr1 * K32_STRIDE + xc);
if (x1_ok) { const device half4 *p1 = (const device half4 *)(xp1 + k); xd1[0] = p1[0]; xd1[1] = p1[1]; } else { xd1[0] = half4(0); xd1[1] = half4(0); }
}
threadgroup half4 *wd4 = (threadgroup half4 *)(smem.k.ws + wo * K32_STRIDE + hp * 16);
const half d = hd * half(ls[j]), m = hm * half(lm[j]);
wd4[0] = fma(half4(as_type<uchar4>((qv.x >> shift) & 0x0F0F0F0Fu)), d, m);
wd4[1] = fma(half4(as_type<uchar4>((qv.y >> shift) & 0x0F0F0F0Fu)), d, m);
wd4[2] = fma(half4(as_type<uchar4>((qv.z >> shift) & 0x0F0F0F0Fu)), d, m);
wd4[3] = fma(half4(as_type<uchar4>((qv.w >> shift) & 0x0F0F0F0Fu)), d, m);
threadgroup_barrier(mem_flags::mem_threadgroup);
MM_MMA_K32(AR);
threadgroup_barrier(mem_flags::mem_threadgroup);
}
}
}
MM_STORE_TILE(RM, AR);
}
template <uint RM>
[[max_total_threads_per_threadgroup(128)]]
kernel void mm_h_q6_K_t(
const device uchar *w [[buffer(0)]], const device half *x [[buffer(1)]],
device float *y [[buffer(2)]], constant MmParams &p [[buffer(3)]],
uint2 tg [[threadgroup_position_in_grid]], uint tid [[thread_index_in_threadgroup]],
uint sg [[simdgroup_index_in_threadgroup]], uint lane [[thread_index_in_simdgroup]])
{
constexpr uint AR = RM / 16;
threadgroup union { struct { half xs[RM * K32_STRIDE]; half ws[64 * K32_STRIDE]; } k; float sg_tmp[4 * 64]; } smem;
const uint o0 = tg.x * 64, r0 = tg.y * RM, wo = tid / 2, hp = tid & 1;
const bool w_ok = (o0 + wo) < p.n_out;
const device uchar *wrow = w + ulong(w_ok ? (o0 + wo) : 0u) * p.row_bytes;
const uint sr = (RM / 2) * (sg / 2), so = 32 * (sg & 1), xr0 = tid / 4, xc = (tid & 3) * 8, xr1 = xr0 + 32;
const bool x0_ok = (r0 + xr0) < p.n_rows, x1_ok = (RM == 64) && ((r0 + xr1) < p.n_rows);
const device half *xp0 = x + ulong(x0_ok ? (r0 + xr0) : 0u) * p.n_in + xc;
const device half *xp1 = x + ulong(x1_ok ? (r0 + xr1) : 0u) * p.n_in + xc;
simdgroup_float8x8 acc[AR][4];
for (uint a = 0; a < AR; a++) for (uint c = 0; c < 4; c++) acc[a][c] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
const uint n_kb = p.n_in / 256;
for (uint kb = 0; kb < n_kb; kb++) {
const device uchar *b = wrow + ulong(kb) * 210;
const half hd = w_ok ? pre_half_h(b + 208) : half(0);
const device char *sc = (const device char *)(b + 192);
for (uint h = 0; h < 2; h++) {
const device uchar *hi_base = b + 128 + 32 * h + 16 * hp;
const uint hi0 = w_ok ? pre_u32(hi_base + 0) : 0u, hi1 = w_ok ? pre_u32(hi_base + 4) : 0u;
const uint hi2 = w_ok ? pre_u32(hi_base + 8) : 0u, hi3 = w_ok ? pre_u32(hi_base + 12) : 0u;
#pragma unroll
for (uint s = 0; s < 4; s++) {
const uint k = kb * 256 + h * 128 + s * 32;
threadgroup half4 *xd0 = (threadgroup half4 *)(smem.k.xs + xr0 * K32_STRIDE + xc);
if (x0_ok) { const device half4 *p0 = (const device half4 *)(xp0 + k); xd0[0] = p0[0]; xd0[1] = p0[1]; } else { xd0[0] = half4(0); xd0[1] = half4(0); }
if (RM == 64) {
threadgroup half4 *xd1 = (threadgroup half4 *)(smem.k.xs + xr1 * K32_STRIDE + xc);
if (x1_ok) { const device half4 *p1 = (const device half4 *)(xp1 + k); xd1[0] = p1[0]; xd1[1] = p1[1]; } else { xd1[0] = half4(0); xd1[1] = half4(0); }
}
threadgroup half4 *wd4 = (threadgroup half4 *)(smem.k.ws + wo * K32_STRIDE + hp * 16);
if (w_ok) {
const device uchar *lo = b + 64 * h + 32 * (s & 1) + 16 * hp;
const uint lshift = 4 * (s / 2), hshift = 2 * s;
const half d = hd * half(sc[8 * h + 2 * s + hp]), m = -half(32.0h) * d;
const uint c0 = ((pre_u32(lo + 0)  >> lshift) & 0x0F0F0F0Fu) | (((hi0 >> hshift) & 0x03030303u) << 4);
const uint c1 = ((pre_u32(lo + 4)  >> lshift) & 0x0F0F0F0Fu) | (((hi1 >> hshift) & 0x03030303u) << 4);
const uint c2 = ((pre_u32(lo + 8)  >> lshift) & 0x0F0F0F0Fu) | (((hi2 >> hshift) & 0x03030303u) << 4);
const uint c3 = ((pre_u32(lo + 12) >> lshift) & 0x0F0F0F0Fu) | (((hi3 >> hshift) & 0x03030303u) << 4);
wd4[0] = fma(half4(as_type<uchar4>(c0)), d, m);
wd4[1] = fma(half4(as_type<uchar4>(c1)), d, m);
wd4[2] = fma(half4(as_type<uchar4>(c2)), d, m);
wd4[3] = fma(half4(as_type<uchar4>(c3)), d, m);
} else { wd4[0] = half4(0); wd4[1] = half4(0); wd4[2] = half4(0); wd4[3] = half4(0); }
threadgroup_barrier(mem_flags::mem_threadgroup);
MM_MMA_K32(AR);
threadgroup_barrier(mem_flags::mem_threadgroup);
}
}
}
MM_STORE_TILE(RM, AR);
}
#undef MM_MMA_K32
#undef MM_STORE_TILE
template [[host_name("mm_h64_q4_K")]] kernel void mm_h_q4_K_t<64>(
const device uchar *, const device half *, device float *, constant MmParams &, uint2, uint, uint, uint);
template [[host_name("mm_h32_q4_K")]] kernel void mm_h_q4_K_t<32>(
const device uchar *, const device half *, device float *, constant MmParams &, uint2, uint, uint, uint);
template [[host_name("mm_h64_q6_K")]] kernel void mm_h_q6_K_t<64>(
const device uchar *, const device half *, device float *, constant MmParams &, uint2, uint, uint, uint);
template [[host_name("mm_h32_q6_K")]] kernel void mm_h_q6_K_t<32>(
const device uchar *, const device half *, device float *, constant MmParams &, uint2, uint, uint, uint);
[[max_total_threads_per_threadgroup(128)]]
kernel void mv_h1_q4_K(
const device uchar *w [[buffer(0)]],
const device half *x [[buffer(1)]],
device float *y [[buffer(2)]],
constant MmParams &p [[buffer(3)]],
uint tg [[threadgroup_position_in_grid]],
uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
const uint row_idx = tg * 4 + sg;
if (row_idx >= p.n_out) return;
const device uchar *wrow = w + ulong(row_idx) * p.row_bytes;
const uint g = lane / 8;
const uint off4 = (lane & 7) * 4;
const uint j0 = 2 * g, j1 = 2 * g + 1;
float sum = 0.0f;
const uint n_kb = p.n_in / 256;
for (uint kb = 0; kb < n_kb; kb++) {
const device uchar *b = wrow + ulong(kb) * 144;
const float hd = float(pre_half_h(b)), hm = -float(pre_half_h(b + 2));
const device uchar *sc = b + 4;
const uint ls0 = j0 < 4 ? (sc[j0] & 63u) : ((sc[j0 + 4] & 15u) | ((sc[j0 - 4] >> 6) << 4));
const uint lm0 = j0 < 4 ? (sc[j0 + 4] & 63u) : ((uint(sc[j0 + 4]) >> 4) | ((sc[j0] >> 6) << 4));
const uint ls1 = j1 < 4 ? (sc[j1] & 63u) : ((sc[j1 + 4] & 15u) | ((sc[j1 - 4] >> 6) << 4));
const uint lm1 = j1 < 4 ? (sc[j1 + 4] & 63u) : ((uint(sc[j1 + 4]) >> 4) | ((sc[j1] >> 6) << 4));
const float d0 = hd * float(ls0), m0 = hm * float(lm0);
const float d1 = hd * float(ls1), m1 = hm * float(lm1);
const uint q4 = *(const device uint *)(b + 16 + g * 32 + off4);
const float4 xl = float4(*(const device half4 *)(x + kb * 256 + g * 64 + off4));
const float4 xh = float4(*(const device half4 *)(x + kb * 256 + g * 64 + 32 + off4));
const float4 wl = fma(float4(as_type<uchar4>(q4 & 0x0F0F0F0Fu)), d0, m0);
const float4 wh = fma(float4(as_type<uchar4>((q4 >> 4) & 0x0F0F0F0Fu)), d1, m1);
sum += dot(wl, xl) + dot(wh, xh);
}
const float tot = simd_sum(sum);
if (lane == 0) y[row_idx] = tot;
}
template <typename Q>
[[max_total_threads_per_threadgroup(128)]]
kernel void mul_mv_h1(
const device uchar *w [[buffer(0)]],
const device half *x [[buffer(1)]],
device float *y [[buffer(2)]],
constant MmParams &p [[buffer(3)]],
uint tg [[threadgroup_position_in_grid]],
uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
const uint row_idx = tg * 4 + sg;
if (row_idx >= p.n_out) return;
threadgroup half wtmp[4 * 32];
threadgroup half *my_w = wtmp + sg * 32;
const device uchar *wrow = w + ulong(row_idx) * p.row_bytes;
float sum = 0.0f;
for (uint k = 0; k < p.n_in; k += 32) {
if (lane < 2) {
Q::decode(wrow, k, lane, my_w + lane * 16);
}
simdgroup_barrier(mem_flags::mem_threadgroup);
sum = fma(float(my_w[lane]), float(x[k + lane]), sum);
simdgroup_barrier(mem_flags::mem_threadgroup);
}
const float tot = simd_sum(sum);
if (lane == 0) y[row_idx] = tot;
}
constant uint F32_KS = 36;
constant uint F32_OS = 68;
struct PreF_Q4_0 {
static inline void decode(const device uchar *row, uint k, uint part, threadgroup float *ws_col) {
const device uchar *b = row + ulong(k / 32) * 18;
const float d = pre_half(b);
const uint shift = 4 * (part / 2), qoff = 2 + 8 * (part & 1);
const float4 v0 = (float4(as_type<uchar4>((pre_u32(b + qoff)     >> shift) & 0x0F0F0F0Fu)) - 8.0f) * d;
const float4 v1 = (float4(as_type<uchar4>((pre_u32(b + qoff + 4) >> shift) & 0x0F0F0F0Fu)) - 8.0f) * d;
const uint j0 = 8 * part;
for (uint i = 0; i < 4; i++) { ws_col[(j0 + i) * F32_OS] = v0[i]; ws_col[(j0 + 4 + i) * F32_OS] = v1[i]; }
}
};
struct PreF_Q8_0 {
static inline void decode(const device uchar *row, uint k, uint part, threadgroup float *ws_col) {
const device uchar *b = row + ulong(k / 32) * 34;
const float d = pre_half(b);
const float4 v0 = float4(as_type<char4>(pre_u32(b + 2 + 8 * part))) * d;
const float4 v1 = float4(as_type<char4>(pre_u32(b + 6 + 8 * part))) * d;
const uint j0 = 8 * part;
for (uint i = 0; i < 4; i++) { ws_col[(j0 + i) * F32_OS] = v0[i]; ws_col[(j0 + 4 + i) * F32_OS] = v1[i]; }
}
};
struct PreF_Q4_K {
static inline void decode(const device uchar *row, uint k, uint part, threadgroup float *ws_col) {
const device uchar *b = row + ulong(k / 256) * 144;
const uint j = (k % 256) / 32, shift = 4 * (j & 1);
const device uchar *sc = b + 4;
const uint ls = j < 4 ? (sc[j] & 63u) : ((sc[j + 4] & 15u) | ((sc[j - 4] >> 6) << 4));
const uint lm = j < 4 ? (sc[j + 4] & 63u) : ((uint(sc[j + 4]) >> 4) | ((sc[j] >> 6) << 4));
const float d = pre_half(b) * float(ls), m = pre_half(b + 2) * float(lm);
const device uchar *q = b + 16 + 32 * (j / 2) + 8 * part;
const float4 v0 = float4(as_type<uchar4>((pre_u32(q)     >> shift) & 0x0F0F0F0Fu)) * d - m;
const float4 v1 = float4(as_type<uchar4>((pre_u32(q + 4) >> shift) & 0x0F0F0F0Fu)) * d - m;
const uint j0 = 8 * part;
for (uint i = 0; i < 4; i++) { ws_col[(j0 + i) * F32_OS] = v0[i]; ws_col[(j0 + 4 + i) * F32_OS] = v1[i]; }
}
};
struct PreF_Q6_K {
static inline void decode(const device uchar *row, uint k, uint part, threadgroup float *ws_col) {
const device uchar *b = row + ulong(k / 256) * 210;
const uint kb = k % 256, h = kb / 128, s = (kb % 128) / 32;
const device uchar *lo = b + 64 * h + 32 * (s & 1) + 8 * part;
const device uchar *hi = b + 128 + 32 * h + 8 * part;
const uint lshift = 4 * (s / 2), hshift = 2 * s;
const device char *sc = (const device char *)(b + 192 + 8 * h + 2 * s);
const float d = pre_half(b + 208) * float(sc[part / 2]);
const uint c0 = ((pre_u32(lo)     >> lshift) & 0x0F0F0F0Fu) | (((pre_u32(hi)     >> hshift) & 0x03030303u) << 4);
const uint c1 = ((pre_u32(lo + 4) >> lshift) & 0x0F0F0F0Fu) | (((pre_u32(hi + 4) >> hshift) & 0x03030303u) << 4);
const float4 v0 = (float4(as_type<uchar4>(c0)) - 32.0f) * d;
const float4 v1 = (float4(as_type<uchar4>(c1)) - 32.0f) * d;
const uint j0 = 8 * part;
for (uint i = 0; i < 4; i++) { ws_col[(j0 + i) * F32_OS] = v0[i]; ws_col[(j0 + 4 + i) * F32_OS] = v1[i]; }
}
};
struct PreF_F16 {
static inline void decode(const device uchar *row, uint k, uint part, threadgroup float *ws_col) {
const device packed_half4 *p = (const device packed_half4 *)(row + 2 * ulong(k + 8 * part));
const float4 v0 = float4(half4(p[0])), v1 = float4(half4(p[1]));
const uint j0 = 8 * part;
for (uint i = 0; i < 4; i++) { ws_col[(j0 + i) * F32_OS] = v0[i]; ws_col[(j0 + 4 + i) * F32_OS] = v1[i]; }
}
};
struct PreF_BF16 {
static inline void decode(const device uchar *row, uint k, uint part, threadgroup float *ws_col) {
const device packed_ushort4 *p = (const device packed_ushort4 *)(row + 2 * ulong(k + 8 * part));
const float4 v0 = as_type<float4>(uint4(ushort4(p[0])) << 16);
const float4 v1 = as_type<float4>(uint4(ushort4(p[1])) << 16);
const uint j0 = 8 * part;
for (uint i = 0; i < 4; i++) { ws_col[(j0 + i) * F32_OS] = v0[i]; ws_col[(j0 + 4 + i) * F32_OS] = v1[i]; }
}
};
struct PreF_F32 {
static inline void decode(const device uchar *row, uint k, uint part, threadgroup float *ws_col) {
const device packed_float4 *p = (const device packed_float4 *)(row + 4 * ulong(k + 8 * part));
const float4 v0 = float4(p[0]), v1 = float4(p[1]);
const uint j0 = 8 * part;
for (uint i = 0; i < 4; i++) { ws_col[(j0 + i) * F32_OS] = v0[i]; ws_col[(j0 + 4 + i) * F32_OS] = v1[i]; }
}
};
template <typename Q>
[[max_total_threads_per_threadgroup(256)]]
kernel void mul_mm_f64_k32(
const device uchar *w [[buffer(0)]],
const device float *x [[buffer(1)]],
device float *y [[buffer(2)]],
constant MmParams &p [[buffer(3)]],
uint2 tg [[threadgroup_position_in_grid]],
uint tid [[thread_index_in_threadgroup]],
uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
threadgroup union {
struct {
float xs[64 * F32_KS];
float ws[32 * F32_OS];
} k;
float sg_tmp[8 * 64];
} smem;
const uint o0 = tg.x * 64, r0 = tg.y * 64;
const uint wo = tid / 4, part = tid & 3;
const bool w_ok = (o0 + wo) < p.n_out;
const device uchar *wrow = w + ulong(w_ok ? (o0 + wo) : 0u) * p.row_bytes;
const uint sr = 16 * (sg / 2), so = 32 * (sg & 1);
simdgroup_float8x8 acc[2][4];
for (uint a = 0; a < 2; a++)
for (uint c = 0; c < 4; c++)
acc[a][c] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
for (uint k = 0; k < p.n_in; k += 32) {
for (uint e = tid; e < 512; e += 256) {
const uint r = e / 8, c = (e & 7) * 4;
const float4 xv = (r0 + r < p.n_rows)
? float4(*(const device packed_float4 *)(x + ulong(r0 + r) * p.n_in + k + c))
: float4(0.0f);
*(threadgroup float4 *)(smem.k.xs + r * F32_KS + c) = xv;
}
if (w_ok) {
Q::decode(wrow, k, part, smem.k.ws + wo);
} else {
const uint j0 = 8 * part;
for (uint i = 0; i < 8; i++) smem.k.ws[(j0 + i) * F32_OS + wo] = 0.0f;
}
threadgroup_barrier(mem_flags::mem_threadgroup);
for (uint kk = 0; kk < 32; kk += 8) {
simdgroup_float8x8 xa[2], wb[4];
for (uint a = 0; a < 2; a++) simdgroup_load(xa[a], smem.k.xs + (sr + 8 * a) * F32_KS + kk, F32_KS);
for (uint c = 0; c < 4; c++) simdgroup_load(wb[c], smem.k.ws + kk * F32_OS + so + 8 * c, F32_OS);
for (uint a = 0; a < 2; a++)
for (uint c = 0; c < 4; c++)
simdgroup_multiply_accumulate(acc[a][c], xa[a], wb[c], acc[a][c]);
}
threadgroup_barrier(mem_flags::mem_threadgroup);
}
if (r0 + 64 <= p.n_rows && o0 + 64 <= p.n_out) {
for (uint a = 0; a < 2; a++)
for (uint c = 0; c < 4; c++)
simdgroup_store(acc[a][c], y + ulong(r0 + sr + 8 * a) * p.y_stride + o0 + so + 8 * c, p.y_stride);
} else {
threadgroup float *sg_out = smem.sg_tmp + sg * 64;
for (uint a = 0; a < 2; a++) {
for (uint c = 0; c < 4; c++) {
simdgroup_store(acc[a][c], sg_out, 8);
simdgroup_barrier(mem_flags::mem_threadgroup);
for (uint idx = lane; idx < 64; idx += 32) {
const uint rr = r0 + sr + 8 * a + (idx / 8);
const uint cc = o0 + so + 8 * c + (idx & 7);
if (rr < p.n_rows && cc < p.n_out) {
y[ulong(rr) * p.y_stride + cc] = sg_out[idx];
}
}
simdgroup_barrier(mem_flags::mem_threadgroup);
}
}
}
}
#define MM_INST(NAME, Q16, QF) \
template [[host_name("mm_h64_" NAME)]] kernel void mul_mm_h_k32<Q16, 64>( \
const device uchar *, const device half *, device float *, constant MmParams &, uint2, uint, uint, uint); \
template [[host_name("mm_h32_" NAME)]] kernel void mul_mm_h_k32<Q16, 32>( \
const device uchar *, const device half *, device float *, constant MmParams &, uint2, uint, uint, uint); \
template [[host_name("mv_h1_" NAME)]] kernel void mul_mv_h1<Q16>( \
const device uchar *, const device half *, device float *, constant MmParams &, uint, uint, uint); \
template [[host_name("mm_f64_" NAME)]] kernel void mul_mm_f64_k32<QF>( \
const device uchar *, const device float *, device float *, constant MmParams &, uint2, uint, uint, uint);
MM_INST("q4_0", Dec16_Q4_0, PreF_Q4_0)
MM_INST("q8_0", Dec16_Q8_0, PreF_Q8_0)
template [[host_name("mm_f64_q4_K")]] kernel void mul_mm_f64_k32<PreF_Q4_K>(
const device uchar *, const device float *, device float *, constant MmParams &, uint2, uint, uint, uint);
template [[host_name("mv_h1_q6_K")]] kernel void mul_mv_h1<Dec16_Q6_K>(
const device uchar *, const device half *, device float *, constant MmParams &, uint, uint, uint);
template [[host_name("mm_f64_q6_K")]] kernel void mul_mm_f64_k32<PreF_Q6_K>(
const device uchar *, const device float *, device float *, constant MmParams &, uint2, uint, uint, uint);
MM_INST("f16",  Dec16_F16,  PreF_F16)
MM_INST("bf16", Dec16_BF16, PreF_BF16)
MM_INST("f32",  Dec16_F32,  PreF_F32)
#undef MM_INST
struct EmQ4_0 {
static inline float at(const device uchar *r, uint j) {
const device uchar *b = r + ulong(j / 32) * 18;
const uint i = j % 32;
return pre_half(b) * (float((b[2 + (i % 16)] >> (4 * (i / 16))) & 15u) - 8.0f);
}
};
struct EmQ8_0 {
static inline float at(const device uchar *r, uint j) {
const device uchar *b = r + ulong(j / 32) * 34;
return pre_half(b) * float(((const device char *)(b + 2))[j % 32]);
}
};
struct EmQ4_K {
static inline float at(const device uchar *r, uint j) {
const device uchar *b = r + ulong(j / 256) * 144;
const device uchar *sc = b + 4;
const uint k = j % 256, s = k / 32;
const uint ls = s < 4 ? (sc[s] & 63u) : ((sc[s + 4] & 15u) | ((sc[s - 4] >> 6) << 4));
const uint lm = s < 4 ? (sc[s + 4] & 63u) : ((uint(sc[s + 4]) >> 4) | ((sc[s] >> 6) << 4));
const uint q = (b[16 + 32 * (s / 2) + (k % 32)] >> (4 * (s & 1))) & 15u;
return pre_half(b) * float(ls) * float(q) - pre_half(b + 2) * float(lm);
}
};
struct EmQ6_K {
static inline float at(const device uchar *r, uint j) {
const device uchar *b = r + ulong(j / 256) * 210;
const uint k = j % 256;
const uint h = k / 128, rem = k % 128, quad = rem / 32, i = rem % 32;
const device uchar *lo = b + 64 * h;
const device uchar *hi = b + 128 + 32 * h;
const uchar l = lo[i + (quad & 1) * 32];
const uint low = (quad < 2) ? (l & 15u) : (l >> 4);
const uint v = low | (((hi[i] >> (2 * quad)) & 3u) << 4);
const float d = pre_half(b + 208);
const float sc = float(((const device char *)(b + 192))[k / 16]);
return d * sc * (float(int(v)) - 32.0f);
}
};
struct EmF16 {
static inline float at(const device uchar *r, uint j) { return pre_half(r + 2 * ulong(j)); }
};
struct EmBF16 {
static inline float at(const device uchar *r, uint j) {
return as_type<float>(uint(((const device ushort *)r)[j]) << 16);
}
};
struct EmF32 {
static inline float at(const device uchar *r, uint j) { return ((const device float *)r)[j]; }
};
template <typename Q>
kernel void embed_lookup(
const device uint *tokens [[buffer(0)]],
const device uchar *weight [[buffer(1)]],
device float *out [[buffer(2)]],
constant EmbedParams &p [[buffer(3)]],
uint2 gid [[thread_position_in_grid]])
{
if (gid.x >= p.d_model || gid.y >= p.n_rows) return;
const uint tid = tokens[gid.y];
out[ulong(gid.y) * p.d_model + gid.x] = Q::at(weight + ulong(tid) * p.row_bytes, gid.x);
}
#define EMBED_INST(NAME, Q) \
template [[host_name("embed_" NAME)]] kernel void embed_lookup<Q>( \
const device uint *, const device uchar *, device float *, constant EmbedParams &, uint2);
EMBED_INST("q4_0", EmQ4_0)
EMBED_INST("q8_0", EmQ8_0)
EMBED_INST("q4_K", EmQ4_K)
EMBED_INST("q6_K", EmQ6_K)
EMBED_INST("f16",  EmF16)
EMBED_INST("bf16", EmBF16)
EMBED_INST("f32",  EmF32)
#undef EMBED_INST
template <typename OUT_T>
static inline void rms_norm_finish(const device float4 *xr, const device float4 *wr, device vec<OUT_T, 4> *o,
thread float4 reg[4], float sum, uint n4, uint dim, float eps,
uint t, uint nt, uint lane, uint sg, threadgroup float *part) {
sum = simd_sum(sum);
if (lane == 0) part[sg] = sum;
threadgroup_barrier(mem_flags::mem_threadgroup);
if (sg == 0) {
float s = simd_sum(lane < (nt + 31) / 32 ? part[lane] : 0.0f);
if (lane == 0) part[0] = s;
}
threadgroup_barrier(mem_flags::mem_threadgroup);
const float inv = rsqrt(part[0] / float(dim) + eps);
for (uint i = t, k = 0; i < n4; i += nt, k++) o[i] = vec<OUT_T, 4>(((k < 4) ? reg[k] : xr[i]) * inv * wr[i]);
}
template <typename OUT_T>
kernel void rms_norm_t(
const device float *x [[buffer(0)]], const device float *w [[buffer(1)]],
device OUT_T *out [[buffer(2)]], constant NormParams &p [[buffer(3)]],
uint row [[threadgroup_position_in_grid]], uint t [[thread_index_in_threadgroup]],
uint nt [[threads_per_threadgroup]], uint lane [[thread_index_in_simdgroup]], uint sg [[simdgroup_index_in_threadgroup]])
{
if (row >= p.n_rows) return;
threadgroup float part[32];
const uint n4 = p.dim / 4;
const device float4 *xr = (const device float4 *)(x + ulong(row + p.row_offset) * p.dim);
float4 reg[4]; float sum = 0.0f;
for (uint i = t, k = 0; i < n4; i += nt, k++) { float4 v = xr[i]; if (k < 4) reg[k] = v; sum += dot(v, v); }
rms_norm_finish<OUT_T>(xr, (const device float4 *)w, (device vec<OUT_T, 4> *)(out + ulong(row) * p.dim), reg, sum, n4, p.dim, p.eps, t, nt, lane, sg, part);
}
template <typename OUT_T>
kernel void add_rms_norm_t(
device float *x [[buffer(0)]], const device float *delta [[buffer(1)]], const device float *w [[buffer(2)]],
device OUT_T *out [[buffer(3)]], constant NormParams &p [[buffer(4)]],
uint row [[threadgroup_position_in_grid]], uint t [[thread_index_in_threadgroup]],
uint nt [[threads_per_threadgroup]], uint lane [[thread_index_in_simdgroup]], uint sg [[simdgroup_index_in_threadgroup]])
{
if (row >= p.n_rows) return;
threadgroup float part[32];
const uint n4 = p.dim / 4;
const ulong roff = ulong(row + p.row_offset) * p.dim;
device float4 *xr = (device float4 *)(x + roff);
const device float4 *dr = (const device float4 *)(delta + roff);
float4 reg[4]; float sum = 0.0f;
for (uint i = t, k = 0; i < n4; i += nt, k++) { float4 v = xr[i] + dr[i]; xr[i] = v; if (k < 4) reg[k] = v; sum += dot(v, v); }
rms_norm_finish<OUT_T>(xr, (const device float4 *)w, (device vec<OUT_T, 4> *)(out + ulong(row) * p.dim), reg, sum, n4, p.dim, p.eps, t, nt, lane, sg, part);
}
template <typename OUT_T>
kernel void damped_add_rms_norm_t(
device float *x [[buffer(0)]], const device float *delta [[buffer(1)]], device float *x_start [[buffer(2)]],
const device float *w [[buffer(3)]], device OUT_T *out [[buffer(4)]], constant DampedNormParams &p [[buffer(5)]],
uint row [[threadgroup_position_in_grid]], uint t [[thread_index_in_threadgroup]],
uint nt [[threads_per_threadgroup]], uint lane [[thread_index_in_simdgroup]], uint sg [[simdgroup_index_in_threadgroup]])
{
if (row >= p.n_rows) return;
threadgroup float part[32];
const uint n4 = p.dim / 4;
const ulong roff = ulong(row + p.row_offset) * p.dim;
device float4 *xr = (device float4 *)(x + roff);
const device float4 *dr = (const device float4 *)(delta + roff);
device float4 *xs = (device float4 *)(x_start + roff);
const bool do_copy = (p.copy_to_start != 0u);
float4 reg[4]; float sum = 0.0f;
for (uint i = t, k = 0; i < n4; i += nt, k++) {
float4 xsv = xs[i];
float4 v = fma(p.step, (xr[i] + dr[i]) - xsv, xsv);
xr[i] = v;
if (do_copy) xs[i] = v;
if (k < 4) reg[k] = v;
sum += dot(v, v);
}
rms_norm_finish<OUT_T>(xr, (const device float4 *)w, (device vec<OUT_T, 4> *)(out + ulong(row) * p.dim), reg, sum, n4, p.dim, p.eps, t, nt, lane, sg, part);
}
template <typename OUT_T>
kernel void blend_rms_norm_t(
const device float *x_seg0 [[buffer(0)]], const device float *x_seg1 [[buffer(1)]],
device float *x_out [[buffer(2)]], device float *x_pref_out [[buffer(3)]],
const device float *w [[buffer(4)]], device OUT_T *out [[buffer(5)]], constant DampedNormParams &p [[buffer(6)]],
uint row [[threadgroup_position_in_grid]], uint t [[thread_index_in_threadgroup]],
uint nt [[threads_per_threadgroup]], uint lane [[thread_index_in_simdgroup]], uint sg [[simdgroup_index_in_threadgroup]])
{
if (row >= p.n_rows) return;
threadgroup float part[32];
const uint n4 = p.dim / 4;
const ulong roff = ulong(row + p.row_offset) * p.dim;
const device float4 *s0 = (const device float4 *)(x_seg0 + roff);
const device float4 *s1 = (const device float4 *)(x_seg1 + roff);
device float4 *xo = (device float4 *)(x_out + roff);
device float4 *xp = (device float4 *)(x_pref_out + roff);
float4 reg[4]; float sum = 0.0f;
for (uint i = t, k = 0; i < n4; i += nt, k++) {
float4 a = s0[i];
float4 v = fma(p.step, s1[i] - a, a);
xo[i] = v;
xp[i] = v;
if (k < 4) reg[k] = v;
sum += dot(v, v);
}
rms_norm_finish<OUT_T>(xo, (const device float4 *)w, (device vec<OUT_T, 4> *)(out + ulong(row) * p.dim), reg, sum, n4, p.dim, p.eps, t, nt, lane, sg, part);
}
template [[host_name("rms_norm_f")]] kernel void rms_norm_t<float>(const device float *, const device float *, device float *, constant NormParams &, uint, uint, uint, uint, uint);
template [[host_name("rms_norm_h")]] kernel void rms_norm_t<half>(const device float *, const device float *, device half *, constant NormParams &, uint, uint, uint, uint, uint);
template [[host_name("add_rms_norm_f")]] kernel void add_rms_norm_t<float>(device float *, const device float *, const device float *, device float *, constant NormParams &, uint, uint, uint, uint, uint);
template [[host_name("add_rms_norm_h")]] kernel void add_rms_norm_t<half>(device float *, const device float *, const device float *, device half *, constant NormParams &, uint, uint, uint, uint, uint);
template [[host_name("damped_add_rms_norm_f")]] kernel void damped_add_rms_norm_t<float>(device float *, const device float *, device float *, const device float *, device float *, constant DampedNormParams &, uint, uint, uint, uint, uint);
template [[host_name("damped_add_rms_norm_h")]] kernel void damped_add_rms_norm_t<half>(device float *, const device float *, device float *, const device float *, device half *, constant DampedNormParams &, uint, uint, uint, uint, uint);
template [[host_name("blend_rms_norm_f")]] kernel void blend_rms_norm_t<float>(const device float *, const device float *, device float *, device float *, const device float *, device float *, constant DampedNormParams &, uint, uint, uint, uint, uint);
template [[host_name("blend_rms_norm_h")]] kernel void blend_rms_norm_t<half>(const device float *, const device float *, device float *, device float *, const device float *, device half *, constant DampedNormParams &, uint, uint, uint, uint, uint);
[[max_total_threads_per_threadgroup(512)]]
kernel void damped_add_rms_norm_h_pack_sme(
device float *x [[buffer(0)]],
const device float *delta [[buffer(1)]],
device float *x_start [[buffer(2)]],
const device float *w [[buffer(3)]],
device uint *out_h [[buffer(4)]],
device uint *xp [[buffer(5)]],
constant DampedNormParams &p [[buffer(6)]],
uint mb [[threadgroup_position_in_grid]],
uint tid [[thread_index_in_threadgroup]],
uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
threadgroup uint tile[16][33];
const uint gr = mb * 16 + sg;
const bool ok = gr < p.n_rows;
const uint k2_n = p.dim / 2;
const uint n_chunks = k2_n / 32;
float inv = 0.0f;
if (ok) {
const ulong roff = ulong(gr + p.row_offset) * p.dim;
device float2 *xr = (device float2 *)(x + roff);
const device float2 *dr = (const device float2 *)(delta + roff);
device float2 *xs = (device float2 *)(x_start + roff);
const bool do_copy = (p.copy_to_start != 0u);
float ss = 0.0f;
for (uint i = lane; i < k2_n; i += 32) {
float2 xsv = xs[i];
float2 v = fma(p.step, (xr[i] + dr[i]) - xsv, xsv);
xr[i] = v;
if (do_copy) xs[i] = v;
ss = fma(v.x, v.x, fma(v.y, v.y, ss));
}
inv = rsqrt(simd_sum(ss) / float(p.dim) + p.eps);
}
const device float2 *wr = (const device float2 *)w;
const device float2 *xr_r = ok ? (const device float2 *)(x + ulong(gr + p.row_offset) * p.dim) : nullptr;
device uint *oh = ok ? (out_h + ulong(gr) * k2_n) : nullptr;
const uint tr = tid & 15;
const uint tc = tid >> 4;
for (uint ch = 0; ch < n_chunks; ch++) {
const uint k2 = ch * 32 + lane;
uint packed = 0u;
if (ok) {
packed = as_type<uint>(half2(xr_r[k2] * inv * wr[k2]));
oh[k2] = packed;
}
tile[sg][lane] = packed;
threadgroup_barrier(mem_flags::mem_threadgroup);
xp[(ulong(mb) * k2_n + ch * 32 + tc) * 16 + tr] = tile[tr][tc];
threadgroup_barrier(mem_flags::mem_threadgroup);
}
}
[[max_total_threads_per_threadgroup(512)]]
kernel void blend_rms_norm_h_pack_sme(
const device float *x_seg0 [[buffer(0)]],
const device float *x_seg1 [[buffer(1)]],
device float *x_out [[buffer(2)]],
device float *x_pref_out [[buffer(3)]],
const device float *w [[buffer(4)]],
device uint *out_h [[buffer(5)]],
device uint *xp [[buffer(6)]],
constant DampedNormParams &p [[buffer(7)]],
uint mb [[threadgroup_position_in_grid]],
uint tid [[thread_index_in_threadgroup]],
uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
threadgroup uint tile[16][33];
const uint gr = mb * 16 + sg;
const bool ok = gr < p.n_rows;
const uint k2_n = p.dim / 2;
const uint n_chunks = k2_n / 32;
float inv = 0.0f;
if (ok) {
const ulong roff = ulong(gr + p.row_offset) * p.dim;
const device float2 *s0 = (const device float2 *)(x_seg0 + roff);
const device float2 *s1 = (const device float2 *)(x_seg1 + roff);
device float2 *xo = (device float2 *)(x_out + roff);
device float2 *xpo = (device float2 *)(x_pref_out + roff);
float ss = 0.0f;
for (uint i = lane; i < k2_n; i += 32) {
float2 a = s0[i];
float2 v = fma(p.step, s1[i] - a, a);
xo[i] = v;
xpo[i] = v;
ss = fma(v.x, v.x, fma(v.y, v.y, ss));
}
inv = rsqrt(simd_sum(ss) / float(p.dim) + p.eps);
}
const device float2 *wr = (const device float2 *)w;
const device float2 *xr_r = ok ? (const device float2 *)(x_out + ulong(gr + p.row_offset) * p.dim) : nullptr;
device uint *oh = ok ? (out_h + ulong(gr) * k2_n) : nullptr;
const uint tr = tid & 15;
const uint tc = tid >> 4;
for (uint ch = 0; ch < n_chunks; ch++) {
const uint k2 = ch * 32 + lane;
uint packed = 0u;
if (ok) {
packed = as_type<uint>(half2(xr_r[k2] * inv * wr[k2]));
oh[k2] = packed;
}
tile[sg][lane] = packed;
threadgroup_barrier(mem_flags::mem_threadgroup);
xp[(ulong(mb) * k2_n + ch * 32 + tc) * 16 + tr] = tile[tr][tc];
threadgroup_barrier(mem_flags::mem_threadgroup);
}
}
[[max_total_threads_per_threadgroup(512)]]
kernel void add_rms_norm_h_pack_sme(
device float *x [[buffer(0)]],
const device float *delta [[buffer(1)]],
const device float *w [[buffer(2)]],
device uint *out_h [[buffer(3)]],
device uint *xp [[buffer(4)]],
constant NormParams &p [[buffer(5)]],
uint mb [[threadgroup_position_in_grid]],
uint tid [[thread_index_in_threadgroup]],
uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
threadgroup uint tile[16][33];
const uint gr = mb * 16 + sg;
const bool ok = gr < p.n_rows;
const uint k2_n = p.dim / 2;
const uint n_chunks = k2_n / 32;
float inv = 0.0f;
if (ok) {
device float2 *xr = (device float2 *)(x + ulong(gr + p.row_offset) * p.dim);
const device float2 *dr = (const device float2 *)(delta + ulong(gr + p.row_offset) * p.dim);
float ss = 0.0f;
for (uint i = lane; i < k2_n; i += 32) {
float2 v = xr[i] + dr[i];
xr[i] = v;
ss = fma(v.x, v.x, fma(v.y, v.y, ss));
}
inv = rsqrt(simd_sum(ss) / float(p.dim) + p.eps);
}
const device float2 *wr = (const device float2 *)w;
const device float2 *xr_r = ok ? (const device float2 *)(x + ulong(gr + p.row_offset) * p.dim) : nullptr;
device uint *oh = ok ? (out_h + ulong(gr) * k2_n) : nullptr;
const uint tr = tid & 15;
const uint tc = tid >> 4;
for (uint ch = 0; ch < n_chunks; ch++) {
const uint k2 = ch * 32 + lane;
uint packed = 0u;
if (ok) {
packed = as_type<uint>(half2(xr_r[k2] * inv * wr[k2]));
oh[k2] = packed;
}
tile[sg][lane] = packed;
threadgroup_barrier(mem_flags::mem_threadgroup);
xp[(ulong(mb) * k2_n + ch * 32 + tc) * 16 + tr] = tile[tr][tc];
threadgroup_barrier(mem_flags::mem_threadgroup);
}
}
kernel void add_inplace(
device float4 *x [[buffer(0)]],
const device float4 *delta [[buffer(1)]],
constant ElemParams &p [[buffer(2)]],
uint gid [[thread_position_in_grid]])
{
if (gid < p.n / 4) {
x[gid] += delta[gid];
}
}
[[max_total_threads_per_threadgroup(256)]]
kernel void pack_x_sme_h16(
const device uint *x [[buffer(0)]],
device uint *xp [[buffer(1)]],
constant MmParams &p [[buffer(2)]],
uint2 tg [[threadgroup_position_in_grid]],
uint2 tid [[thread_position_in_threadgroup]])
{
threadgroup uint tile[16][17];
const uint k2_n = p.n_in / 2;
const uint k2_base = tg.x * 16;
const uint mb = tg.y;
const uint gr = mb * 16 + tid.y;
const uint k2_in = k2_base + tid.x;
tile[tid.y][tid.x] = (gr < p.n_rows && k2_in < k2_n) ? x[ulong(gr) * k2_n + k2_in] : 0u;
threadgroup_barrier(mem_flags::mem_threadgroup);
const uint k2_out = k2_base + tid.y;
if (k2_out < k2_n) {
xp[(ulong(mb) * k2_n + k2_out) * 16 + tid.x] = tile[tid.x][tid.y];
}
}
kernel void swiglu_f32(
const device float4 *gate [[buffer(0)]],
const device float4 *up [[buffer(1)]],
device float4 *out [[buffer(2)]],
constant ElemParams &p [[buffer(3)]],
uint gid [[thread_position_in_grid]])
{
if (gid < p.n / 4) {
float4 g = gate[gid];
float4 s = g / (1.0f + precise::exp(-g));
out[gid] = s * up[gid];
}
}
kernel void swiglu_h16(
const device float4 *gate [[buffer(0)]],
const device float4 *up [[buffer(1)]],
device half4 *out [[buffer(2)]],
constant ElemParams &p [[buffer(3)]],
uint gid [[thread_position_in_grid]])
{
if (gid < p.n / 4) {
float4 g = gate[gid];
float4 s = g / (1.0f + precise::exp(-g));
out[gid] = half4(s * up[gid]);
}
}
[[max_total_threads_per_threadgroup(256)]]
kernel void swiglu_h16_pack_sme(
const device float2 *gate [[buffer(0)]],
const device float2 *up [[buffer(1)]],
device uint *out_h [[buffer(2)]],
device uint *xp [[buffer(3)]],
constant MmParams &p [[buffer(4)]],
uint2 tg [[threadgroup_position_in_grid]],
uint2 tid [[thread_position_in_threadgroup]])
{
threadgroup uint tile[16][17];
const uint k2_n = p.n_in / 2;
const uint k2_base = tg.x * 16;
const uint mb = tg.y;
const uint gr = mb * 16 + tid.y;
const uint k2_in = k2_base + tid.x;
uint packed = 0u;
if (gr < p.n_rows && k2_in < k2_n) {
const ulong idx = ulong(gr) * k2_n + k2_in;
const float2 g = gate[idx];
const float2 u = up[idx];
const half2 res = half2((g / (1.0f + precise::exp(-g))) * u);
packed = as_type<uint>(res);
out_h[idx] = packed;
}
tile[tid.y][tid.x] = packed;
threadgroup_barrier(mem_flags::mem_threadgroup);
const uint k2_out = k2_base + tid.y;
if (k2_out < k2_n) {
xp[(ulong(mb) * k2_n + k2_out) * 16 + tid.x] = tile[tid.x][tid.y];
}
}
static inline void qk_norm_rope_core(
const device float *src, const device float *norm_w, const device float *inv_freqs,
device float *dst, uint head_dim, uint rope_dim, float pos_f, float eps, uint lane)
{
float ss = 0.0f;
for (uint d = lane; d < head_dim; d += 32) { float v = src[d]; ss += v * v; }
const float inv = rsqrt(simd_sum(ss) / float(head_dim) + eps);
const uint half_r = rope_dim / 2;
for (uint j = lane; j < half_r; j += 32) {
const float x1 = src[j] * inv * norm_w[j];
const float x2 = src[half_r + j] * inv * norm_w[half_r + j];
float s, c;
s = precise::sincos(pos_f * inv_freqs[j], c);
dst[j] = x1 * c - x2 * s;
dst[half_r + j] = x1 * s + x2 * c;
}
for (uint d = rope_dim + lane; d < head_dim; d += 32) dst[d] = src[d] * inv * norm_w[d];
}
kernel void qk_norm_rope_q(
const device float *qg [[buffer(0)]], const device float *q_norm [[buffer(1)]],
const device float *inv_freqs [[buffer(2)]], device float *q_out [[buffer(3)]],
constant QkRopeQParams &p [[buffer(4)]], uint2 tg [[threadgroup_position_in_grid]], uint lane [[thread_index_in_simdgroup]])
{
if (tg.x >= p.n_heads || tg.y >= p.t_len) return;
const uint qt = p.n_heads * p.head_dim;
qk_norm_rope_core(qg + ulong(tg.y) * 2 * qt + ulong(tg.x) * 2 * p.head_dim, q_norm, inv_freqs,
q_out + ulong(tg.y) * qt + ulong(tg.x) * p.head_dim,
p.head_dim, p.rope_dim, float(p.prev_pos + tg.y), p.eps, lane);
}
kernel void qk_norm_rope_q_packed(
const device float *qg [[buffer(0)]], const device float *q_norm [[buffer(1)]],
const device float *inv_freqs [[buffer(2)]], device float *q_out [[buffer(3)]],
const device uint *tok_lpos [[buffer(4)]], constant QkRopeQParams &p [[buffer(5)]],
uint2 tg [[threadgroup_position_in_grid]], uint lane [[thread_index_in_simdgroup]])
{
if (tg.x >= p.n_heads || tg.y >= p.t_len) return;
const uint qt = p.n_heads * p.head_dim;
qk_norm_rope_core(qg + ulong(tg.y) * 2 * qt + ulong(tg.x) * 2 * p.head_dim, q_norm, inv_freqs,
q_out + ulong(tg.y) * qt + ulong(tg.x) * p.head_dim,
p.head_dim, p.rope_dim, float(tok_lpos[tg.y]), p.eps, lane);
}
kernel void qk_norm_rope_k(
const device float *k_new [[buffer(0)]], const device float *k_norm [[buffer(1)]],
const device float *inv_freqs [[buffer(2)]], device float *kv_k [[buffer(3)]],
constant QkRopeKParams &p [[buffer(4)]], uint2 tg [[threadgroup_position_in_grid]], uint lane [[thread_index_in_simdgroup]])
{
if (tg.x >= p.n_kv_heads || tg.y >= p.t_len) return;
const uint kvt = p.n_kv_heads * p.head_dim;
qk_norm_rope_core(k_new + ulong(tg.y) * kvt + ulong(tg.x) * p.head_dim, k_norm, inv_freqs,
kv_k + ulong(p.prev_pos + tg.y) * kvt + ulong(tg.x) * p.head_dim,
p.head_dim, p.rope_dim, float(p.prev_pos + tg.y), p.eps, lane);
}
kernel void qk_norm_rope_k_packed(
const device float *k_new [[buffer(0)]], const device float *k_norm [[buffer(1)]],
const device float *inv_freqs [[buffer(2)]], device float *kv_k [[buffer(3)]],
const device uint *tok_lpos [[buffer(4)]], constant QkRopeKParams &p [[buffer(5)]],
uint2 tg [[threadgroup_position_in_grid]], uint lane [[thread_index_in_simdgroup]])
{
if (tg.x >= p.n_kv_heads || tg.y >= p.t_len) return;
const uint kvt = p.n_kv_heads * p.head_dim;
qk_norm_rope_core(k_new + ulong(tg.y) * kvt + ulong(tg.x) * p.head_dim, k_norm, inv_freqs,
kv_k + ulong(tg.y) * kvt + ulong(tg.x) * p.head_dim,
p.head_dim, p.rope_dim, float(tok_lpos[tg.y]), p.eps, lane);
}
kernel void copy_v_to_kv(
const device float4 *v_new [[buffer(0)]],
device float4 *kv_v [[buffer(1)]],
constant CopyVParams &p [[buffer(2)]],
uint gid [[thread_position_in_grid]])
{
if (gid < p.n_elems / 4) {
kv_v[(p.dst_offset / 4) + gid] = v_new[gid];
}
}
template <typename OUT_T>
static inline void sdpa_flash256_core(
const device float *q, const device float *kv_k, const device float *kv_v,
const device float *kv_k_pref, const device float *kv_v_pref, uint pref_len,
const device float *qg, device OUT_T *out,
uint t_len, uint total_seq, uint prev_pos, uint n_heads, uint n_kv_heads,
uint is_causal, float scale, uint h, uint r0, uint tid, uint sg, uint lane,
threadgroup half *q_s, threadgroup half *kv_s,
threadgroup float (*s_part)[16 * 20], threadgroup half *p_s)
{
if (h >= n_heads || r0 >= t_len) return;
const uint kh = h / (n_heads / n_kv_heads);
const uint q_total = n_heads * 256, kv_total = n_kv_heads * 256;
const uint sg_r = sg / 2, sg_d = sg & 1;
const uint my_r0 = sg_r * 8, my_d0 = sg_d * 128;
for (uint e = tid; e < 16 * 64; e += 128) {
const uint qr = e / 64, qc = (e & 63) * 4;
const float4 qv = (r0 + qr < t_len)
? (*(const device float4 *)(q + ulong(r0 + qr) * q_total + ulong(h) * 256 + qc) * scale)
: float4(0.0f);
*(threadgroup half4 *)(q_s + qr * 264 + qc) = half4(qv);
}
threadgroup_barrier(mem_flags::mem_threadgroup);
simdgroup_float8x8 o_acc[16];
for (uint j = 0; j < 16; j++) o_acc[j] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
float m_row = -FLT_MAX, l_row = 0.0f;
const uint max_valid = (is_causal != 0) ? (prev_pos + min(r0 + 15, t_len - 1) + 1) : total_seq;
for (uint k0 = 0; k0 < max_valid; k0 += 16) {
for (uint e = tid; e < 16 * 64; e += 128) {
const uint kr = e / 64, kc = (e & 63) * 4;
const uint s = k0 + kr;
float4 kv = float4(0.0f);
if (s < total_seq) {
const device float *ks = (s < pref_len)
? (kv_k_pref + ulong(s) * kv_total)
: (kv_k + ulong(s - pref_len) * kv_total);
kv = *(const device float4 *)(ks + ulong(kh) * 256 + kc);
}
*(threadgroup half4 *)(kv_s + kr * 264 + kc) = half4(kv);
}
threadgroup_barrier(mem_flags::mem_threadgroup);
simdgroup_float8x8 s_acc[2];
s_acc[0] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
s_acc[1] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
for (uint dd = 0; dd < 128; dd += 8) {
simdgroup_half8x8 qa, kb0, kb1;
simdgroup_load(qa,  q_s  + my_r0 * 264 + my_d0 + dd, 264);
simdgroup_load(kb0, kv_s + 0 * 264     + my_d0 + dd, 264, ulong2(0, 0), true);
simdgroup_load(kb1, kv_s + 8 * 264     + my_d0 + dd, 264, ulong2(0, 0), true);
simdgroup_multiply_accumulate(s_acc[0], qa, kb0, s_acc[0]);
simdgroup_multiply_accumulate(s_acc[1], qa, kb1, s_acc[1]);
}
simdgroup_store(s_acc[0], s_part[sg_d] + my_r0 * 20,     20);
simdgroup_store(s_acc[1], s_part[sg_d] + my_r0 * 20 + 8, 20);
threadgroup_barrier(mem_flags::mem_threadgroup);
float row_scale[8];
for (uint r = 0; r < 8; r++) {
const uint gr = r0 + my_r0 + r, gk = k0 + lane;
const uint valid_lim = (is_causal != 0) ? (prev_pos + gr + 1) : total_seq;
const bool ok = (lane < 16) && (gr < t_len) && (gk < valid_lim);
const float sv = ok ? (s_part[0][(my_r0 + r) * 20 + lane] + s_part[1][(my_r0 + r) * 20 + lane]) : -FLT_MAX;
const float m_old = simd_shuffle(m_row, r);
const float m_new = max(m_old, simd_max(sv));
const float alpha = (k0 == 0 || m_old == -FLT_MAX) ? 0.0f : precise::exp(m_old - m_new);
const float pv = ok ? precise::exp(sv - m_new) : 0.0f;
const float l_new = simd_shuffle(l_row, r) * alpha + simd_sum(pv);
if (lane == r) { m_row = m_new; l_row = l_new; }
row_scale[r] = alpha;
if (sg_d == 0 && lane < 16) p_s[(my_r0 + r) * 20 + lane] = half(pv);
}
threadgroup_barrier(mem_flags::mem_threadgroup);
for (uint e = tid; e < 16 * 64; e += 128) {
const uint kr = e / 64, kc = (e & 63) * 4;
const uint s = k0 + kr;
float4 vv = float4(0.0f);
if (s < total_seq) {
const device float *vs = (s < pref_len)
? (kv_v_pref + ulong(s) * kv_total)
: (kv_v + ulong(s - pref_len) * kv_total);
vv = *(const device float4 *)(vs + ulong(kh) * 256 + kc);
}
*(threadgroup half4 *)(kv_s + kr * 264 + kc) = half4(vv);
}
if (k0 > 0 && sg_d == 0) {
for (uint r = 0; r < 8; r++)
if (lane < 8) s_part[0][(my_r0 + r) * 20 + lane] = (lane == r) ? row_scale[r] : 0.0f;
}
threadgroup_barrier(mem_flags::mem_threadgroup);
if (k0 > 0) {
simdgroup_float8x8 dm;
simdgroup_load(dm, s_part[0] + my_r0 * 20, 20);
for (uint j = 0; j < 16; j++) simdgroup_multiply(o_acc[j], dm, o_acc[j]);
}
simdgroup_half8x8 pa0, pa1;
simdgroup_load(pa0, p_s + my_r0 * 20 + 0, 20);
simdgroup_load(pa1, p_s + my_r0 * 20 + 8, 20);
for (uint j = 0; j < 16; j++) {
simdgroup_half8x8 vb0, vb1;
simdgroup_load(vb0, kv_s + 0 * 264 + my_d0 + 8 * j, 264);
simdgroup_load(vb1, kv_s + 8 * 264 + my_d0 + 8 * j, 264);
simdgroup_multiply_accumulate(o_acc[j], pa0, vb0, o_acc[j]);
simdgroup_multiply_accumulate(o_acc[j], pa1, vb1, o_acc[j]);
}
threadgroup_barrier(mem_flags::mem_threadgroup);
}
threadgroup float *o_stage = (threadgroup float *)kv_s;
for (uint sub = 0; sub < 2; sub++) {
const uint d_off = my_d0 + sub * 64;
for (uint c = 0; c < 8; c++)
simdgroup_store(o_acc[sub * 8 + c], o_stage + my_r0 * 128 + sg_d * 64 + c * 8, 128);
simdgroup_barrier(mem_flags::mem_threadgroup);
for (uint r = 0; r < 8; r++) {
const uint gr = r0 + my_r0 + r;
if (gr < t_len) {
const float inv_l = 1.0f / max(simd_shuffle(l_row, r), 1e-30f);
const device float *g_ptr = qg + ulong(gr) * 2 * q_total + ulong(h) * 512 + 256 + d_off;
device OUT_T *dst = out + ulong(gr) * q_total + ulong(h) * 256 + d_off;
for (uint d = lane; d < 64; d += 32) {
const float sig = 1.0f / (1.0f + precise::exp(-g_ptr[d]));
dst[d] = OUT_T((o_stage[(my_r0 + r) * 128 + sg_d * 64 + d] * inv_l) * sig);
}
}
}
simdgroup_barrier(mem_flags::mem_threadgroup);
}
}
template <typename OUT_T>
[[max_total_threads_per_threadgroup(128)]]
kernel void gqa_sdpa_flash256(
const device float *q [[buffer(0)]], const device float *kv_k [[buffer(1)]],
const device float *kv_v [[buffer(2)]], const device float *qg [[buffer(3)]],
device OUT_T *out [[buffer(4)]], constant AttnParams &p [[buffer(5)]],
uint2 tg [[threadgroup_position_in_grid]], uint tid [[thread_index_in_threadgroup]],
uint sg [[simdgroup_index_in_threadgroup]], uint lane [[thread_index_in_simdgroup]])
{
threadgroup half q_s[16 * 264], kv_s[16 * 264], p_s[16 * 20];
threadgroup float s_part[2][16 * 20];
sdpa_flash256_core<OUT_T>(
q, kv_k, kv_v, kv_k, kv_v, 0u, qg, out, p.t_len, p.total_seq, p.prev_pos,
p.n_heads, p.n_kv_heads, p.is_causal, p.scale, tg.x, tg.y * 16,
tid, sg, lane, q_s, kv_s, s_part, p_s);
}
[[max_total_threads_per_threadgroup(128)]]
kernel void gqa_sdpa_flash256_packed_h(
const device float *q_all [[buffer(0)]], const device float *kv_k_all [[buffer(1)]],
const device float *kv_v_all [[buffer(2)]], const device float *qg_all [[buffer(3)]],
device half *out_all [[buffer(4)]], const device uint *seq_bounds [[buffer(5)]],
constant AttnPackedParams &p [[buffer(6)]],
uint3 tg [[threadgroup_position_in_grid]], uint tid [[thread_index_in_threadgroup]],
uint sg [[simdgroup_index_in_threadgroup]], uint lane [[thread_index_in_simdgroup]])
{
threadgroup half q_s[16 * 264], kv_s[16 * 264], p_s[16 * 20];
threadgroup float s_part[2][16 * 20];
if (tg.z >= p.batch_size) return;
const uint s0 = seq_bounds[2 * tg.z], slen = seq_bounds[2 * tg.z + 1];
const uint qt = p.n_heads * 256, kvt = p.n_kv_heads * 256;
sdpa_flash256_core<half>(
q_all + ulong(s0) * qt,
kv_k_all + ulong(p.pref_len + s0) * kvt, kv_v_all + ulong(p.pref_len + s0) * kvt,
kv_k_all, kv_v_all, p.pref_len,
qg_all + ulong(s0) * 2 * qt, out_all + ulong(s0) * qt,
slen, p.pref_len + slen, p.pref_len, p.n_heads, p.n_kv_heads, p.is_causal, p.scale,
tg.x, tg.y * 16, tid, sg, lane, q_s, kv_s, s_part, p_s);
}
template [[host_name("gqa_sdpa_flash256_h")]] kernel void gqa_sdpa_flash256<half>(
const device float *, const device float *, const device float *, const device float *,
device half *, constant AttnParams &, uint2, uint, uint, uint);
template [[host_name("gqa_sdpa_flash256_f")]] kernel void gqa_sdpa_flash256<float>(
const device float *, const device float *, const device float *, const device float *,
device float *, constant AttnParams &, uint2, uint, uint, uint);
template <typename OUT_T>
static inline void sdpa_splitk_1row_core(
const device float *q_ptr, const device float *k_base, const device float *v_base,
const device float *k_pref, const device float *v_pref, uint pref_len,
const device float *g_ptr, device OUT_T *o_ptr,
uint kv_total, uint head_dim, uint valid_len, float scale, uint sg, uint lane,
threadgroup float *sm_m, threadgroup float *sm_l, threadgroup float *sm_o)
{
const uint n_chunks = head_dim / 32;
float qv[8], ov[8];
for (uint c = 0; c < n_chunks; c++) { qv[c] = q_ptr[c * 32 + lane] * scale; ov[c] = 0.0f; }
float m_run = -FLT_MAX, l_run = 0.0f;
for (uint s = sg; s < valid_len; s += 4) {
const device float *ks = (s < pref_len) ? (k_pref + ulong(s) * kv_total) : (k_base + ulong(s - pref_len) * kv_total);
float dot_p = 0.0f;
for (uint c = 0; c < n_chunks; c++) dot_p = fma(qv[c], ks[c * 32 + lane], dot_p);
const float score = simd_sum(dot_p);
const float m_new = max(m_run, score);
const float alpha = (l_run == 0.0f) ? 0.0f : precise::exp(m_run - m_new);
const float w = precise::exp(score - m_new);
l_run = l_run * alpha + w;
m_run = m_new;
const device float *vs = (s < pref_len) ? (v_pref + ulong(s) * kv_total) : (v_base + ulong(s - pref_len) * kv_total);
for (uint c = 0; c < n_chunks; c++) ov[c] = fma(w, vs[c * 32 + lane], ov[c] * alpha);
}
if (lane == 0) { sm_m[sg] = m_run; sm_l[sg] = l_run; }
for (uint c = 0; c < n_chunks; c++) sm_o[sg * 256 + c * 32 + lane] = ov[c];
threadgroup_barrier(mem_flags::mem_threadgroup);
if (sg == 0) {
const float m_all = max(max(sm_m[0], sm_m[1]), max(sm_m[2], sm_m[3]));
const float s0 = (sm_l[0] > 0.0f) ? precise::exp(sm_m[0] - m_all) : 0.0f;
const float s1 = (sm_l[1] > 0.0f) ? precise::exp(sm_m[1] - m_all) : 0.0f;
const float s2 = (sm_l[2] > 0.0f) ? precise::exp(sm_m[2] - m_all) : 0.0f;
const float s3 = (sm_l[3] > 0.0f) ? precise::exp(sm_m[3] - m_all) : 0.0f;
const float l_all = sm_l[0] * s0 + sm_l[1] * s1 + sm_l[2] * s2 + sm_l[3] * s3;
const float inv_l = (l_all > 0.0f) ? (1.0f / l_all) : 0.0f;
for (uint c = 0; c < n_chunks; c++) {
const uint d = c * 32 + lane;
const float val = sm_o[0 * 256 + d] * s0 + sm_o[1 * 256 + d] * s1
+ sm_o[2 * 256 + d] * s2 + sm_o[3 * 256 + d] * s3;
const float sig = 1.0f / (1.0f + precise::exp(-g_ptr[d]));
o_ptr[d] = OUT_T((val * inv_l) * sig);
}
}
}
template <typename OUT_T>
[[max_total_threads_per_threadgroup(128)]]
kernel void gqa_sdpa_gated_t(
const device float *q [[buffer(0)]], const device float *kv_k [[buffer(1)]],
const device float *kv_v [[buffer(2)]], const device float *qg [[buffer(3)]],
device OUT_T *out [[buffer(4)]], constant AttnParams &p [[buffer(5)]],
uint2 tg [[threadgroup_position_in_grid]], uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
const uint h = tg.x;
if (h >= p.n_heads) return;
const uint kh = h / (p.n_heads / p.n_kv_heads);
const uint q_total = p.n_heads * p.head_dim, kv_total = p.n_kv_heads * p.head_dim;
if (p.t_len == 1) {
threadgroup float sm_m[4], sm_l[4], sm_o[4 * 256];
const uint valid_len = (p.is_causal != 0) ? (p.prev_pos + 1) : p.total_seq;
sdpa_splitk_1row_core<OUT_T>(
q + ulong(h) * p.head_dim, kv_k + ulong(kh) * p.head_dim, kv_v + ulong(kh) * p.head_dim,
kv_k + ulong(kh) * p.head_dim, kv_v + ulong(kh) * p.head_dim, 0u,
qg + ulong(h) * 2 * p.head_dim + p.head_dim, out + ulong(h) * p.head_dim,
kv_total, p.head_dim, valid_len, p.scale, sg, lane, sm_m, sm_l, sm_o);
return;
}
const uint t = tg.y * 4 + sg;
if (t >= p.t_len) return;
const uint n_chunks = p.head_dim / 32;
const uint valid_len = (p.is_causal != 0) ? (p.prev_pos + t + 1) : p.total_seq;
const device float *q_ptr = q + ulong(t) * q_total + ulong(h) * p.head_dim;
float qv[8], ov[8];
for (uint c = 0; c < n_chunks; c++) { qv[c] = q_ptr[c * 32 + lane] * p.scale; ov[c] = 0.0f; }
float m_run = -FLT_MAX, l_run = 0.0f;
const device float *k_base = kv_k + ulong(kh) * p.head_dim;
const device float *v_base = kv_v + ulong(kh) * p.head_dim;
for (uint s = 0; s < valid_len; s++) {
const device float *ks = k_base + ulong(s) * kv_total;
float dot_p = 0.0f;
for (uint c = 0; c < n_chunks; c++) dot_p = fma(qv[c], ks[c * 32 + lane], dot_p);
const float score = simd_sum(dot_p);
const float m_new = max(m_run, score);
const float alpha = (s == 0) ? 0.0f : precise::exp(m_run - m_new);
const float w = precise::exp(score - m_new);
l_run = l_run * alpha + w;
m_run = m_new;
const device float *vs = v_base + ulong(s) * kv_total;
for (uint c = 0; c < n_chunks; c++) ov[c] = fma(w, vs[c * 32 + lane], ov[c] * alpha);
}
const float inv_l = (l_run > 0.0f) ? (1.0f / l_run) : 0.0f;
const device float *g_ptr = qg + ulong(t) * 2 * q_total + ulong(h) * 2 * p.head_dim + p.head_dim;
device OUT_T *o_ptr = out + ulong(t) * q_total + ulong(h) * p.head_dim;
for (uint c = 0; c < n_chunks; c++) {
const uint d = c * 32 + lane;
const float sig = 1.0f / (1.0f + precise::exp(-g_ptr[d]));
o_ptr[d] = OUT_T((ov[c] * inv_l) * sig);
}
}
[[max_total_threads_per_threadgroup(128)]]
kernel void gqa_sdpa_gated_packed_last_h(
const device float *q_last [[buffer(0)]], const device float *kv_k_all [[buffer(1)]],
const device float *kv_v_all [[buffer(2)]], const device float *qg_last [[buffer(3)]],
device half *out_last [[buffer(4)]], const device uint *seq_bounds [[buffer(5)]],
constant AttnPackedParams &p [[buffer(6)]],
uint2 tg [[threadgroup_position_in_grid]], uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
threadgroup float sm_m[4], sm_l[4], sm_o[4 * 256];
const uint h = tg.x, b = tg.y;
if (h >= p.n_heads || b >= p.batch_size) return;
const uint s0 = seq_bounds[2 * b], slen = seq_bounds[2 * b + 1];
const uint kh = h / (p.n_heads / p.n_kv_heads);
const uint q_total = p.n_heads * p.head_dim, kv_total = p.n_kv_heads * p.head_dim;
sdpa_splitk_1row_core<half>(
q_last + ulong(b) * q_total + ulong(h) * p.head_dim,
kv_k_all + ulong(p.pref_len + s0) * kv_total + ulong(kh) * p.head_dim,
kv_v_all + ulong(p.pref_len + s0) * kv_total + ulong(kh) * p.head_dim,
kv_k_all + ulong(kh) * p.head_dim, kv_v_all + ulong(kh) * p.head_dim, p.pref_len,
qg_last + ulong(b) * 2 * q_total + ulong(h) * 2 * p.head_dim + p.head_dim,
out_last + ulong(b) * q_total + ulong(h) * p.head_dim,
kv_total, p.head_dim, p.pref_len + slen, p.scale, sg, lane, sm_m, sm_l, sm_o);
}
template [[host_name("gqa_sdpa_gated_h")]] kernel void gqa_sdpa_gated_t<half>(
const device float *, const device float *, const device float *, const device float *,
device half *, constant AttnParams &, uint2, uint, uint);
template [[host_name("gqa_sdpa_gated_f")]] kernel void gqa_sdpa_gated_t<float>(
const device float *, const device float *, const device float *, const device float *,
device float *, constant AttnParams &, uint2, uint, uint);
kernel void gather_rows_h(
const device half4 *src [[buffer(0)]], const device uint *indices [[buffer(1)]],
device half4 *dst [[buffer(2)]], constant GatherParams &p [[buffer(3)]], uint2 gid [[thread_position_in_grid]])
{
const uint d4 = p.dim / 4;
if (gid.x < d4 && gid.y < p.n_rows) dst[ulong(gid.y) * d4 + gid.x] = src[ulong(indices[gid.y]) * d4 + gid.x];
}
kernel void gather_rows_f(
const device float4 *src [[buffer(0)]], const device uint *indices [[buffer(1)]],
device float4 *dst [[buffer(2)]], constant GatherParams &p [[buffer(3)]], uint2 gid [[thread_position_in_grid]])
{
const uint d4 = p.dim / 4;
if (gid.x < d4 && gid.y < p.n_rows) dst[ulong(gid.y) * d4 + gid.x] = src[ulong(indices[gid.y]) * d4 + gid.x];
}
kernel void assemble_prefix_suffix_f(
const device float4 *pref_x [[buffer(0)]], const device float4 *suf_x [[buffer(1)]],
const device uint *src_map [[buffer(2)]], device float4 *dst_x [[buffer(3)]],
constant AssembleParams &p [[buffer(4)]], uint2 gid [[thread_position_in_grid]])
{
const uint d4 = p.dim / 4;
if (gid.x >= d4 || gid.y >= p.total_rows) return;
const uint m = src_map[gid.y];
dst_x[ulong(gid.y) * d4 + gid.x] = ((m & 0x80000000u) == 0u)
? pref_x[ulong(m) * d4 + gid.x]
: suf_x[ulong(m & 0x7FFFFFFFu) * d4 + gid.x];
}
