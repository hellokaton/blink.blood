struct SsmBetaParams {
uint t_len;
uint nv;
uint write_log_g;
};
struct SsmConvParams {
uint t_len;
uint qkv_dim;
uint qkvg_dim;
uint has_prev_state;
};
struct SsmL2Params {
uint t_len;
uint nk;
uint dk;
uint qkv_dim;
float eps;
float q_scale;
};
struct SsmConvL2Params {
uint t_len;
uint nk;
uint nv;
uint dk;
uint qkv_dim;
uint qkvg_dim;
uint has_prev_state;
float eps;
float q_scale;
};
struct DeltaNetParams {
uint t_len;
uint nk;
uint nv;
uint qkv_dim;
uint has_prev_state;
uint write_state;
};
struct DeltaNetChunkParams {
uint t_len;
uint nk;
uint nv;
uint qkv_dim;
uint has_prev_state;
uint write_state;
uint n_chunks;
};
struct SsmConvL2PackedParams {
uint max_len;
uint nk;
uint nv;
uint dk;
uint qkv_dim;
uint qkvg_dim;
uint has_prev_state;
float eps;
float q_scale;
uint batch_size;
};
struct DeltaNetPackedParams {
uint nk;
uint nv;
uint qkv_dim;
uint has_prev_state;
uint batch_size;
};
struct SsmNormGateParams {
uint t_len;
uint nv;
uint dv;
uint qkv_dim;
uint qkvg_dim;
float eps;
};
kernel void ssm_beta_expg(
const device float *ba [[buffer(0)]],
const device float *ssm_a [[buffer(1)]],
const device float *dt_bias [[buffer(2)]],
device float *beta [[buffer(3)]],
device float *exp_g [[buffer(4)]],
constant SsmBetaParams &p [[buffer(5)]],
uint2 gid [[thread_position_in_grid]])
{
const uint hv = gid.x;
const uint t = gid.y;
if (hv >= p.nv || t >= p.t_len) return;
const ulong ba_off = ulong(t) * 2 * p.nv;
const float b_raw = ba[ba_off + hv];
const float a_raw = ba[ba_off + p.nv + hv] + dt_bias[hv];
const float sp = (a_raw > 20.0f) ? a_raw : precise::log(1.0f + precise::exp(a_raw));
const float g = ssm_a[hv] * sp;
const ulong dst = ulong(t) * p.nv + hv;
beta[dst] = 1.0f / (1.0f + precise::exp(-b_raw));
exp_g[dst] = (p.write_log_g != 0u) ? g : precise::exp(g);
}
kernel void ssm_conv1d_silu(
const device float *qkvg [[buffer(0)]],
const device float *conv_state [[buffer(1)]],
const device float4 *conv_w [[buffer(2)]],
device float *out [[buffer(3)]],
constant SsmConvParams &p [[buffer(4)]],
uint2 gid [[thread_position_in_grid]])
{
const uint c = gid.x;
const uint t = gid.y;
if (c >= p.qkv_dim || t >= p.t_len) return;
const float v0 = (t >= 3) ? qkvg[ulong(t - 3) * p.qkvg_dim + c]
: (p.has_prev_state ? conv_state[ulong(t) * p.qkv_dim + c] : 0.0f);
const float v1 = (t >= 2) ? qkvg[ulong(t - 2) * p.qkvg_dim + c]
: (p.has_prev_state ? conv_state[ulong(t + 1) * p.qkv_dim + c] : 0.0f);
const float v2 = (t >= 1) ? qkvg[ulong(t - 1) * p.qkvg_dim + c]
: (p.has_prev_state ? conv_state[ulong(t + 2) * p.qkv_dim + c] : 0.0f);
const float v3 = qkvg[ulong(t) * p.qkvg_dim + c];
const float4 w = conv_w[c];
const float y = fma(v3, w.w, fma(v2, w.z, fma(v1, w.y, v0 * w.x)));
out[ulong(t) * p.qkv_dim + c] = y / (1.0f + precise::exp(-y));
}
static inline void ssm_conv1d_silu_l2_h128_core(
const device float *qkvg_b, const device float *conv_state, const device float4 *conv_w,
device float *out_b, uint slen, uint nk, uint nv, uint qkv_dim, uint qkvg_dim,
uint has_prev_state, float eps, float q_scale, uint head, uint t0, uint lane)
{
if (head >= 2 * nk + nv || t0 >= slen) return;
const uint t_end = min(t0 + 32, slen);
const uint c = head * 128 + lane * 4;
const float4 cw0 = conv_w[c + 0], cw1 = conv_w[c + 1], cw2 = conv_w[c + 2], cw3 = conv_w[c + 3];
const float4 w0 = float4(cw0.x, cw1.x, cw2.x, cw3.x);
const float4 w1 = float4(cw0.y, cw1.y, cw2.y, cw3.y);
const float4 w2 = float4(cw0.z, cw1.z, cw2.z, cw3.z);
const float4 w3 = float4(cw0.w, cw1.w, cw2.w, cw3.w);
const bool is_q = head < nk, is_k = (head >= nk) && (head < 2 * nk);
const float scale = is_q ? q_scale : 1.0f;
float4 v0 = (t0 >= 3) ? *(const device float4 *)(qkvg_b + ulong(t0 - 3) * qkvg_dim + c)
: (has_prev_state ? *(const device float4 *)(conv_state + ulong(t0) * qkv_dim + c) : float4(0.0f));
float4 v1 = (t0 >= 2) ? *(const device float4 *)(qkvg_b + ulong(t0 - 2) * qkvg_dim + c)
: (has_prev_state ? *(const device float4 *)(conv_state + ulong(t0 + 1) * qkv_dim + c) : float4(0.0f));
float4 v2 = (t0 >= 1) ? *(const device float4 *)(qkvg_b + ulong(t0 - 1) * qkvg_dim + c)
: (has_prev_state ? *(const device float4 *)(conv_state + ulong(t0 + 2) * qkv_dim + c) : float4(0.0f));
for (uint t = t0; t < t_end; t++) {
const float4 v3 = *(const device float4 *)(qkvg_b + ulong(t) * qkvg_dim + c);
const float4 y = fma(v3, w3, fma(v2, w2, fma(v1, w1, v0 * w0)));
float4 s = y / (1.0f + precise::exp(-y));
if (is_q || is_k) s *= scale * rsqrt(simd_sum(dot(s, s)) + eps);
*(device float4 *)(out_b + ulong(t) * qkv_dim + c) = s;
v0 = v1; v1 = v2; v2 = v3;
}
}
[[max_total_threads_per_threadgroup(32)]]
kernel void ssm_conv1d_silu_l2_h128(
const device float *qkvg [[buffer(0)]],
const device float *conv_state [[buffer(1)]],
const device float4 *conv_w [[buffer(2)]],
device float *out [[buffer(3)]],
constant SsmConvL2Params &p [[buffer(4)]],
uint2 tg [[threadgroup_position_in_grid]],
uint lane [[thread_index_in_simdgroup]])
{
ssm_conv1d_silu_l2_h128_core(
qkvg, conv_state, conv_w, out, p.t_len, p.nk, p.nv, p.qkv_dim, p.qkvg_dim,
p.has_prev_state, p.eps, p.q_scale, tg.x, tg.y * 32, lane);
}
[[max_total_threads_per_threadgroup(32)]]
kernel void ssm_conv1d_silu_l2_h128_packed(
const device float *qkvg [[buffer(0)]],
const device float *conv_state [[buffer(1)]],
const device float4 *conv_w [[buffer(2)]],
device float *out [[buffer(3)]],
const device uint *seq_bounds [[buffer(4)]],
constant SsmConvL2PackedParams &p [[buffer(5)]],
uint3 tg [[threadgroup_position_in_grid]],
uint lane [[thread_index_in_simdgroup]])
{
if (tg.z >= p.batch_size) return;
const uint s0 = seq_bounds[2 * tg.z], slen = seq_bounds[2 * tg.z + 1];
ssm_conv1d_silu_l2_h128_core(
qkvg + ulong(s0) * p.qkvg_dim, conv_state, conv_w, out + ulong(s0) * p.qkv_dim,
slen, p.nk, p.nv, p.qkv_dim, p.qkvg_dim, p.has_prev_state, p.eps, p.q_scale,
tg.x, tg.y * 32, lane);
}
kernel void ssm_conv_state_update(
const device float *qkvg [[buffer(0)]],
device float *conv_state [[buffer(1)]],
constant SsmConvParams &p [[buffer(2)]],
uint c [[thread_position_in_grid]])
{
if (c >= p.qkv_dim) return;
if (p.t_len >= 3) {
conv_state[ulong(0) * p.qkv_dim + c] = qkvg[ulong(p.t_len - 3) * p.qkvg_dim + c];
conv_state[ulong(1) * p.qkv_dim + c] = qkvg[ulong(p.t_len - 2) * p.qkvg_dim + c];
conv_state[ulong(2) * p.qkv_dim + c] = qkvg[ulong(p.t_len - 1) * p.qkvg_dim + c];
} else {
float prev0 = p.has_prev_state ? conv_state[ulong(0) * p.qkv_dim + c] : 0.0f;
float prev1 = p.has_prev_state ? conv_state[ulong(1) * p.qkv_dim + c] : 0.0f;
float prev2 = p.has_prev_state ? conv_state[ulong(2) * p.qkv_dim + c] : 0.0f;
if (p.t_len == 1) {
conv_state[ulong(0) * p.qkv_dim + c] = prev1;
conv_state[ulong(1) * p.qkv_dim + c] = prev2;
conv_state[ulong(2) * p.qkv_dim + c] = qkvg[c];
} else if (p.t_len == 2) {
conv_state[ulong(0) * p.qkv_dim + c] = prev2;
conv_state[ulong(1) * p.qkv_dim + c] = qkvg[c];
conv_state[ulong(2) * p.qkv_dim + c] = qkvg[ulong(p.qkvg_dim) + c];
}
}
}
kernel void ssm_l2_norm_qk(
device float *qkv [[buffer(0)]],
constant SsmL2Params &p [[buffer(1)]],
uint2 tg [[threadgroup_position_in_grid]],
uint lane [[thread_index_in_simdgroup]])
{
const uint hk = tg.x;
const uint t = tg.y;
if (hk >= p.nk || t >= p.t_len) return;
const ulong base = ulong(t) * p.qkv_dim;
device float *qp = qkv + base + ulong(hk) * p.dk;
device float *kp = qkv + base + ulong(p.nk + hk) * p.dk;
float qss = 0.0f;
float kss = 0.0f;
for (uint d = lane; d < p.dk; d += 32) {
float qv = qp[d];
float kv = kp[d];
qss = fma(qv, qv, qss);
kss = fma(kv, kv, kss);
}
const float q_inv = p.q_scale * rsqrt(simd_sum(qss) + p.eps);
const float k_inv = rsqrt(simd_sum(kss) + p.eps);
for (uint d = lane; d < p.dk; d += 32) {
qp[d] *= q_inv;
kp[d] *= k_inv;
}
}
static inline void deltanet_head128_core(
const device float *qkv, const device float *beta_buf, const device float *expg_buf,
device float *s_mat, device float *ssm_out,
uint s0, uint slen, uint nk, uint nv, uint qkv_dim,
uint has_prev_state, uint write_state, uint tgx, uint hv, uint sg, uint lane)
{
const uint j0 = tgx * 32 + sg * 8;
if (hv >= nv || j0 >= 128) return;
const uint hk = hv % nk, k_start = nk * 128, v_start = 2 * k_start, i0 = lane * 4;
device float *s_head = s_mat + ulong(hv) * 16384;
float4 a0 = 0, a1 = 0, a2 = 0, a3 = 0, b0 = 0, b1 = 0, b2 = 0, b3 = 0;
if (has_prev_state != 0) {
a0 = *(const device float4 *)(s_head + ulong(i0 + 0) * 128 + j0);
a1 = *(const device float4 *)(s_head + ulong(i0 + 1) * 128 + j0);
a2 = *(const device float4 *)(s_head + ulong(i0 + 2) * 128 + j0);
a3 = *(const device float4 *)(s_head + ulong(i0 + 3) * 128 + j0);
b0 = *(const device float4 *)(s_head + ulong(i0 + 0) * 128 + j0 + 4);
b1 = *(const device float4 *)(s_head + ulong(i0 + 1) * 128 + j0 + 4);
b2 = *(const device float4 *)(s_head + ulong(i0 + 2) * 128 + j0 + 4);
b3 = *(const device float4 *)(s_head + ulong(i0 + 3) * 128 + j0 + 4);
}
const uint n_vdv = nv * 128;
for (uint tl = 0; tl < slen; tl++) {
const uint t = s0 + tl;
const float decay = expg_buf[ulong(t) * nv + hv];
const float beta = beta_buf[ulong(t) * nv + hv];
const device float *act = qkv + ulong(t) * qkv_dim;
const float4 qv = *(const device float4 *)(act + ulong(hk) * 128 + i0);
const float4 kv = *(const device float4 *)(act + ulong(k_start + hk * 128) + i0);
const float4 va = *(const device float4 *)(act + ulong(v_start + hv * 128) + j0);
const float4 vb = *(const device float4 *)(act + ulong(v_start + hv * 128) + j0 + 4);
const float4 pka = fma(kv.w, a3, fma(kv.z, a2, fma(kv.y, a1, kv.x * a0)));
const float4 pkb = fma(kv.w, b3, fma(kv.z, b2, fma(kv.y, b1, kv.x * b0)));
const float4 kta = float4(simd_sum(pka.x), simd_sum(pka.y), simd_sum(pka.z), simd_sum(pka.w));
const float4 ktb = float4(simd_sum(pkb.x), simd_sum(pkb.y), simd_sum(pkb.z), simd_sum(pkb.w));
const float4 da = beta * fma(-decay, kta, va);
const float4 db = beta * fma(-decay, ktb, vb);
a0 = fma(kv.x, da, decay * a0); a1 = fma(kv.y, da, decay * a1);
a2 = fma(kv.z, da, decay * a2); a3 = fma(kv.w, da, decay * a3);
b0 = fma(kv.x, db, decay * b0); b1 = fma(kv.y, db, decay * b1);
b2 = fma(kv.z, db, decay * b2); b3 = fma(kv.w, db, decay * b3);
const float4 poa = fma(qv.w, a3, fma(qv.z, a2, fma(qv.y, a1, qv.x * a0)));
const float4 pob = fma(qv.w, b3, fma(qv.z, b2, fma(qv.y, b1, qv.x * b0)));
const float4 oa = float4(simd_sum(poa.x), simd_sum(poa.y), simd_sum(poa.z), simd_sum(poa.w));
const float4 ob = float4(simd_sum(pob.x), simd_sum(pob.y), simd_sum(pob.z), simd_sum(pob.w));
if (lane == 0) {
*(device float4 *)(ssm_out + ulong(t) * n_vdv + ulong(hv) * 128 + j0) = oa;
*(device float4 *)(ssm_out + ulong(t) * n_vdv + ulong(hv) * 128 + j0 + 4) = ob;
}
}
if (write_state != 0) {
*(device float4 *)(s_head + ulong(i0 + 0) * 128 + j0) = a0;
*(device float4 *)(s_head + ulong(i0 + 1) * 128 + j0) = a1;
*(device float4 *)(s_head + ulong(i0 + 2) * 128 + j0) = a2;
*(device float4 *)(s_head + ulong(i0 + 3) * 128 + j0) = a3;
*(device float4 *)(s_head + ulong(i0 + 0) * 128 + j0 + 4) = b0;
*(device float4 *)(s_head + ulong(i0 + 1) * 128 + j0 + 4) = b1;
*(device float4 *)(s_head + ulong(i0 + 2) * 128 + j0 + 4) = b2;
*(device float4 *)(s_head + ulong(i0 + 3) * 128 + j0 + 4) = b3;
}
}
[[max_total_threads_per_threadgroup(128)]]
kernel void deltanet_recurrent_head128(
const device float *qkv [[buffer(0)]],
const device float *beta_buf [[buffer(1)]],
const device float *expg_buf [[buffer(2)]],
device float *s_mat [[buffer(3)]],
device float *ssm_out [[buffer(4)]],
constant DeltaNetParams &p [[buffer(5)]],
uint2 tg [[threadgroup_position_in_grid]],
uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
deltanet_head128_core(
qkv, beta_buf, expg_buf, s_mat, ssm_out,
0, p.t_len, p.nk, p.nv, p.qkv_dim, p.has_prev_state, p.write_state,
tg.x, tg.y, sg, lane);
}
[[max_total_threads_per_threadgroup(128)]]
kernel void deltanet_recurrent_head128_packed(
const device float *qkv [[buffer(0)]],
const device float *beta_buf [[buffer(1)]],
const device float *expg_buf [[buffer(2)]],
device float *s_mat [[buffer(3)]],
device float *ssm_out [[buffer(4)]],
const device uint *seq_bounds [[buffer(5)]],
constant DeltaNetPackedParams &p [[buffer(6)]],
uint3 tg [[threadgroup_position_in_grid]],
uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
if (tg.z >= p.batch_size) return;
deltanet_head128_core(
qkv, beta_buf, expg_buf, s_mat, ssm_out,
seq_bounds[2 * tg.z], seq_bounds[2 * tg.z + 1], p.nk, p.nv, p.qkv_dim,
p.has_prev_state, 0, tg.x, tg.y, sg, lane);
}
// Exact algebraic C=32 Chunkwise Parallel Gated DeltaNet (Stage 1: Parallel WY + Intra-chunk M)
// Grid: (n_chunks, nv, 1), TG: 128 threads (4 simdgroups). Pure FP32 simdgroup_float8x8 MMA.
[[max_total_threads_per_threadgroup(128)]]
kernel void deltanet_chunk_wy32(
const device float *qkv [[buffer(0)]],
const device float *beta_buf [[buffer(1)]],
const device float *g_buf [[buffer(2)]],
device float *chunk_w [[buffer(3)]],
device float *chunk_u0 [[buffer(4)]],
device float *chunk_m [[buffer(5)]],
constant DeltaNetChunkParams &p [[buffer(6)]],
uint2 tg [[threadgroup_position_in_grid]],
uint tid [[thread_index_in_threadgroup]],
uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
const uint c = tg.x, hv = tg.y;
if (c >= p.n_chunks || hv >= p.nv) return;
const uint t0 = c * 32;
const uint clen = min(32u, p.t_len - t0);
const uint hk = hv % p.nk;
const uint k_start = p.nk * 128;
const uint v_start = 2 * k_start;

threadgroup float k_s[32 * 132];
threadgroup float tmp_s[32 * 36];
threadgroup float t_s[32 * 36];
threadgroup float g_cum[32];
threadgroup float b_arr[32];

if (sg == 0) {
const float gv = (lane < clen) ? g_buf[ulong(t0 + lane) * p.nv + hv] : 0.0f;
const float bv = (lane < clen) ? beta_buf[ulong(t0 + lane) * p.nv + hv] : 0.0f;
g_cum[lane] = simd_prefix_inclusive_sum(gv);
b_arr[lane] = bv;
}
for (uint e = tid; e < 32 * 32; e += 128) {
const uint r = e / 32, c4 = (e & 31) * 4;
const float4 kv = (r < clen)
? *(const device float4 *)(qkv + ulong(t0 + r) * p.qkv_dim + ulong(k_start + hk * 128) + c4)
: float4(0.0f);
*(threadgroup float4 *)(k_s + r * 132 + c4) = kv;
}
threadgroup_barrier(mem_flags::mem_threadgroup);

// 1. KK = K @ K^T (32 x 32, lower triangle only: j <= sg)
{
simdgroup_float8x8 kk_acc[4];
for (uint j = 0; j <= sg; j++) kk_acc[j] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
for (uint d = 0; d < 128; d += 8) {
simdgroup_float8x8 ka, kb;
simdgroup_load(ka, k_s + (sg * 8) * 132 + d, 132);
for (uint j = 0; j <= sg; j++) {
simdgroup_load(kb, k_s + (j * 8) * 132 + d, 132, ulong2(0, 0), true);
simdgroup_multiply_accumulate(kk_acc[j], ka, kb, kk_acc[j]);
}
}
for (uint j = 0; j <= sg; j++) simdgroup_store(kk_acc[j], tmp_s + (sg * 8) * 36 + j * 8, 36);
}
threadgroup_barrier(mem_flags::mem_threadgroup);

// 2. Build strictly lower-triangular A[i,j] = beta[i] * exp(G[i]-G[j]) * (k_i . k_j)
for (uint e = tid; e < 1024; e += 128) {
const uint i = e / 32, j = e & 31;
tmp_s[i * 36 + j] = (i > j && i < clen)
? (b_arr[i] * precise::exp(g_cum[i] - g_cum[j]) * tmp_s[i * 36 + j])
: 0.0f;
}
threadgroup_barrier(mem_flags::mem_threadgroup);

// 3. Exact unit lower-triangular inverse T = (I + A)^(-1) into t_s (zero-barrier column-parallel!)
if (sg == 0) {
const uint j = lane;
float tcol[32];
for (uint i = 0; i < 32; i++) tcol[i] = 0.0f;
if (j < clen) {
tcol[j] = 1.0f;
for (uint i = j + 1; i < clen; i++) {
float acc_v = 0.0f;
for (uint m = j; m < i; m++) {
acc_v = fma(-tmp_s[i * 36 + m], tcol[m], acc_v);
}
tcol[i] = acc_v;
}
}
for (uint i = 0; i < 32; i++) t_s[i * 36 + j] = tcol[i];
}
threadgroup_barrier(mem_flags::mem_threadgroup);

// 4. Compute intra-chunk M[i,j] = exp(G[i]-G[j]) * (q_i . k_j) for i >= j (lower triangle only: j <= sg)
{
simdgroup_float8x8 m_acc[4];
for (uint j = 0; j <= sg; j++) m_acc[j] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
for (uint d0 = 0; d0 < 128; d0 += 32) {
for (uint e = tid; e < 32 * 8; e += 128) {
const uint r = e / 8, c4 = (e & 7) * 4;
const float4 qv = (r < clen)
? *(const device float4 *)(qkv + ulong(t0 + r) * p.qkv_dim + ulong(hk) * 128 + d0 + c4)
: float4(0.0f);
*(threadgroup float4 *)(tmp_s + r * 36 + c4) = qv;
}
threadgroup_barrier(mem_flags::mem_threadgroup);
for (uint dd = 0; dd < 32; dd += 8) {
simdgroup_float8x8 qa, kb;
simdgroup_load(qa, tmp_s + (sg * 8) * 36 + dd, 36);
for (uint j = 0; j <= sg; j++) {
simdgroup_load(kb, k_s + (j * 8) * 132 + d0 + dd, 132, ulong2(0, 0), true);
simdgroup_multiply_accumulate(m_acc[j], qa, kb, m_acc[j]);
}
}
threadgroup_barrier(mem_flags::mem_threadgroup);
}
for (uint j = 0; j <= sg; j++) simdgroup_store(m_acc[j], tmp_s + (sg * 8) * 36 + j * 8, 36);
threadgroup_barrier(mem_flags::mem_threadgroup);
device float *m_dst = chunk_m + (ulong(hv) * p.n_chunks + c) * 1024;
for (uint e = tid; e < 1024; e += 128) {
const uint i = e / 32, j = e & 31;
m_dst[e] = (i >= j && i < clen) ? (tmp_s[i * 36 + j] * precise::exp(g_cum[i] - g_cum[j])) : 0.0f;
}
}

// 5. Scale k_s in-place to B_k = diag(beta * exp(G)) * K, then W = T @ B_k -> chunk_w
// Skip W on chunk 0 when has_prev_state == 0 (S_prev == 0, so W @ S_prev == 0 identically!)
if (c > 0u || p.has_prev_state != 0u) {
for (uint e = tid; e < 32 * 32; e += 128) {
const uint r = e / 32, c4 = (e & 31) * 4;
const float sc = (r < clen) ? (b_arr[r] * precise::exp(g_cum[r])) : 0.0f;
*(threadgroup float4 *)(k_s + r * 132 + c4) *= sc;
}
threadgroup_barrier(mem_flags::mem_threadgroup);
device float *w_dst = chunk_w + (ulong(hv) * p.n_chunks * 32 + ulong(c) * 32) * 128;
for (uint d_blk = 0; d_blk < 128; d_blk += 32) {
simdgroup_float8x8 w_acc[4];
for (uint j = 0; j < 4; j++) w_acc[j] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
for (uint m = 0; m <= sg * 8; m += 8) {
simdgroup_float8x8 ta, bb;
simdgroup_load(ta, t_s + (sg * 8) * 36 + m, 36);
for (uint j = 0; j < 4; j++) {
simdgroup_load(bb, k_s + m * 132 + d_blk + j * 8, 132);
simdgroup_multiply_accumulate(w_acc[j], ta, bb, w_acc[j]);
}
}
for (uint j = 0; j < 4; j++) {
simdgroup_store(w_acc[j], w_dst + ulong(sg * 8) * 128 + d_blk + j * 8, 128);
}
}
threadgroup_barrier(mem_flags::mem_threadgroup);
}

// 6. Load B_v = diag(beta) * V into k_s, then U0 = T @ B_v -> chunk_u0
for (uint e = tid; e < 32 * 32; e += 128) {
const uint r = e / 32, c4 = (e & 31) * 4;
const float4 vv = (r < clen)
? (*(const device float4 *)(qkv + ulong(t0 + r) * p.qkv_dim + ulong(v_start + hv * 128) + c4) * b_arr[r])
: float4(0.0f);
*(threadgroup float4 *)(k_s + r * 132 + c4) = vv;
}
threadgroup_barrier(mem_flags::mem_threadgroup);
{
device float *u0_dst = chunk_u0 + (ulong(hv) * p.n_chunks * 32 + ulong(c) * 32) * 128;
for (uint d_blk = 0; d_blk < 128; d_blk += 32) {
simdgroup_float8x8 u_acc[4];
for (uint j = 0; j < 4; j++) u_acc[j] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
for (uint m = 0; m <= sg * 8; m += 8) {
simdgroup_float8x8 ta, vb;
simdgroup_load(ta, t_s + (sg * 8) * 36 + m, 36);
for (uint j = 0; j < 4; j++) {
simdgroup_load(vb, k_s + m * 132 + d_blk + j * 8, 132);
simdgroup_multiply_accumulate(u_acc[j], ta, vb, u_acc[j]);
}
}
for (uint j = 0; j < 4; j++) {
simdgroup_store(u_acc[j], u0_dst + ulong(sg * 8) * 128 + d_blk + j * 8, 128);
}
}
}
}

// Exact algebraic C=32 Chunkwise Parallel Gated DeltaNet (Stage 2: Inter-chunk Scan + Output)
// Grid: (4, nv, 1), TG: 128 threads (4 simdgroups). 32x fewer serial steps than token recurrence!
[[max_total_threads_per_threadgroup(128)]]
kernel void deltanet_chunk_scan_out32(
const device float *qkv [[buffer(0)]],
const device float *g_buf [[buffer(1)]],
const device float *chunk_w [[buffer(2)]],
const device float *chunk_u0 [[buffer(3)]],
const device float *chunk_m [[buffer(4)]],
device float *s_mat [[buffer(5)]],
device float *ssm_out [[buffer(6)]],
constant DeltaNetChunkParams &p [[buffer(7)]],
uint2 tg [[threadgroup_position_in_grid]],
uint tid [[thread_index_in_threadgroup]],
uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
const uint j0 = tg.x * 32, hv = tg.y;
if (hv >= p.nv || j0 >= 128) return;
const uint hk = hv % p.nk;
const uint k_start = p.nk * 128;
const uint n_vdv = p.nv * 128;
device float *s_head = s_mat + ulong(hv) * 16384;

threadgroup float s_smem[128 * 36];
threadgroup float u_smem[32 * 36];
threadgroup float x_smem[32 * 36];
threadgroup float g_cum[32];

if (p.has_prev_state != 0u) {
for (uint e = tid; e < 128 * 8; e += 128) {
const uint d = e / 8, c4 = (e & 7) * 4;
*(threadgroup float4 *)(s_smem + d * 36 + c4) = *(const device float4 *)(s_head + ulong(d) * 128 + j0 + c4);
}
threadgroup_barrier(mem_flags::mem_threadgroup);
}

for (uint c = 0; c < p.n_chunks; c++) {
const uint t0 = c * 32;
const uint clen = min(32u, p.t_len - t0);
const bool s_is_zero = (c == 0u && p.has_prev_state == 0u);
if (sg == 0) {
const float gv = (lane < clen) ? g_buf[ulong(t0 + lane) * p.nv + hv] : 0.0f;
g_cum[lane] = simd_prefix_inclusive_sum(gv);
}
threadgroup_barrier(mem_flags::mem_threadgroup);

// 2A. U = U0 - W @ S (32 x 32 for this dv tile; on chunk 0 with S==0, U = U0 directly!)
const device float *w_c = chunk_w + (ulong(hv) * p.n_chunks * 32 + ulong(c) * 32) * 128;
const device float *u0_c = chunk_u0 + (ulong(hv) * p.n_chunks * 32 + ulong(c) * 32) * 128;
if (s_is_zero) {
for (uint e = tid; e < 32 * 8; e += 128) {
const uint r = e / 8, c4 = (e & 7) * 4;
*(threadgroup float4 *)(u_smem + r * 36 + c4) = (r < clen)
? *(const device float4 *)(u0_c + ulong(r) * 128 + j0 + c4)
: float4(0.0f);
}
threadgroup_barrier(mem_flags::mem_threadgroup);
} else {
simdgroup_float8x8 ws_acc[4];
for (uint j = 0; j < 4; j++) ws_acc[j] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
for (uint d = 0; d < 128; d += 8) {
simdgroup_float8x8 wa, sb;
simdgroup_load(wa, w_c + ulong(sg * 8) * 128 + d, 128);
for (uint j = 0; j < 4; j++) {
simdgroup_load(sb, s_smem + d * 36 + j * 8, 36);
simdgroup_multiply_accumulate(ws_acc[j], wa, sb, ws_acc[j]);
}
}
for (uint j = 0; j < 4; j++) simdgroup_store(ws_acc[j], u_smem + (sg * 8) * 36 + j * 8, 36);
threadgroup_barrier(mem_flags::mem_threadgroup);
for (uint e = tid; e < 32 * 8; e += 128) {
const uint r = e / 8, c4 = (e & 7) * 4;
if (r < clen) {
const float4 u0v = *(const device float4 *)(u0_c + ulong(r) * 128 + j0 + c4);
const float4 wsv = *(threadgroup float4 *)(u_smem + r * 36 + c4);
*(threadgroup float4 *)(u_smem + r * 36 + c4) = u0v - wsv;
} else {
*(threadgroup float4 *)(u_smem + r * 36 + c4) = float4(0.0f);
}
}
threadgroup_barrier(mem_flags::mem_threadgroup);
}

// 2B. O = Q_dec @ S + M @ U -> ssm_out (skip Q_dec @ S when S==0!)
{
simdgroup_float8x8 o_acc[4];
for (uint j = 0; j < 4; j++) o_acc[j] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
if (!s_is_zero) {
for (uint d0 = 0; d0 < 128; d0 += 32) {
for (uint e = tid; e < 32 * 8; e += 128) {
const uint r = e / 8, c4 = (e & 7) * 4;
float4 qv = float4(0.0f);
if (r < clen) {
qv = *(const device float4 *)(qkv + ulong(t0 + r) * p.qkv_dim + ulong(hk) * 128 + d0 + c4)
* precise::exp(g_cum[r]);
}
*(threadgroup float4 *)(x_smem + r * 36 + c4) = qv;
}
threadgroup_barrier(mem_flags::mem_threadgroup);
for (uint dd = 0; dd < 32; dd += 8) {
simdgroup_float8x8 qa, sb;
simdgroup_load(qa, x_smem + (sg * 8) * 36 + dd, 36);
for (uint j = 0; j < 4; j++) {
simdgroup_load(sb, s_smem + (d0 + dd) * 36 + j * 8, 36);
simdgroup_multiply_accumulate(o_acc[j], qa, sb, o_acc[j]);
}
}
threadgroup_barrier(mem_flags::mem_threadgroup);
}
}
const device float *m_c = chunk_m + (ulong(hv) * p.n_chunks + c) * 1024;
for (uint m = 0; m <= sg * 8; m += 8) {
simdgroup_float8x8 ma, ub;
simdgroup_load(ma, m_c + ulong(sg * 8) * 32 + m, 32);
for (uint j = 0; j < 4; j++) {
simdgroup_load(ub, u_smem + m * 36 + j * 8, 36);
simdgroup_multiply_accumulate(o_acc[j], ma, ub, o_acc[j]);
}
}
if (clen == 32u) {
for (uint j = 0; j < 4; j++) {
simdgroup_store(o_acc[j], ssm_out + ulong(t0 + sg * 8) * n_vdv + ulong(hv) * 128 + j0 + j * 8, n_vdv);
}
} else {
for (uint j = 0; j < 4; j++) simdgroup_store(o_acc[j], x_smem + (sg * 8) * 36 + j * 8, 36);
threadgroup_barrier(mem_flags::mem_threadgroup);
for (uint e = tid; e < 32 * 8; e += 128) {
const uint r = e / 8, c4 = (e & 7) * 4;
if (r < clen) {
*(device float4 *)(ssm_out + ulong(t0 + r) * n_vdv + ulong(hv) * 128 + j0 + c4)
= *(threadgroup float4 *)(x_smem + r * 36 + c4);
}
}
threadgroup_barrier(mem_flags::mem_threadgroup);
}
}

// 2C. S = exp(G[clen-1]) * S + K_end^T @ U (skip on final chunk when write_state == 0!)
if (c + 1u < p.n_chunks || p.write_state != 0u) {
const float g_end = g_cum[clen - 1];
const float chunk_decay = precise::exp(g_end);
for (uint d0 = 0; d0 < 128; d0 += 32) {
for (uint e = tid; e < 32 * 8; e += 128) {
const uint r = e / 8, c4 = (e & 7) * 4;
float4 kv = float4(0.0f);
if (r < clen) {
kv = *(const device float4 *)(qkv + ulong(t0 + r) * p.qkv_dim + ulong(k_start + hk * 128) + d0 + c4)
* precise::exp(g_end - g_cum[r]);
}
*(threadgroup float4 *)(x_smem + r * 36 + c4) = kv;
if (!s_is_zero) {
*(threadgroup float4 *)(s_smem + (d0 + r) * 36 + c4) *= chunk_decay;
}
}
threadgroup_barrier(mem_flags::mem_threadgroup);
simdgroup_float8x8 s_acc[4];
if (s_is_zero) {
for (uint j = 0; j < 4; j++) s_acc[j] = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);
} else {
for (uint j = 0; j < 4; j++) simdgroup_load(s_acc[j], s_smem + (d0 + sg * 8) * 36 + j * 8, 36);
}
for (uint m = 0; m < 32; m += 8) {
simdgroup_float8x8 kt, ub;
simdgroup_load(kt, x_smem + m * 36 + sg * 8, 36, ulong2(0, 0), true);
for (uint j = 0; j < 4; j++) {
simdgroup_load(ub, u_smem + m * 36 + j * 8, 36);
simdgroup_multiply_accumulate(s_acc[j], kt, ub, s_acc[j]);
}
}
for (uint j = 0; j < 4; j++) simdgroup_store(s_acc[j], s_smem + (d0 + sg * 8) * 36 + j * 8, 36);
threadgroup_barrier(mem_flags::mem_threadgroup);
}
}
}

if (p.write_state != 0u) {
for (uint e = tid; e < 128 * 8; e += 128) {
const uint d = e / 8, c4 = (e & 7) * 4;
*(device float4 *)(s_head + ulong(d) * 128 + j0 + c4) = *(threadgroup float4 *)(s_smem + d * 36 + c4);
}
}
}
template <typename OUT_T>
kernel void ssm_norm_gate_t(
const device float *ssm_out [[buffer(0)]],
const device float *ssm_norm [[buffer(1)]],
const device float *qkvg [[buffer(2)]],
device OUT_T *out [[buffer(3)]],
constant SsmNormGateParams &p [[buffer(4)]],
uint2 tg [[threadgroup_position_in_grid]],
uint lane [[thread_index_in_simdgroup]])
{
const uint hv = tg.x;
const uint t = tg.y;
if (hv >= p.nv || t >= p.t_len) return;
const uint n_vdv = p.nv * p.dv;
const ulong o_base = ulong(t) * n_vdv + ulong(hv) * p.dv;
const device float *src = ssm_out + o_base;
const device float *z_ptr = qkvg + ulong(t) * p.qkvg_dim + p.qkv_dim + ulong(hv) * p.dv;
device OUT_T *dst = out + o_base;
if (p.dv == 128) {
const uint d = lane * 4;
const float4 sv = *(const device float4 *)(src + d);
const float inv = rsqrt(simd_sum(dot(sv, sv)) * (1.0f / 128.0f) + p.eps);
const float4 nw = *(const device float4 *)(ssm_norm + d);
const float4 gv = *(const device float4 *)(z_ptr + d);
const float4 sg = gv / (1.0f + precise::exp(-gv));
*(device vec<OUT_T, 4> *)(dst + d) = vec<OUT_T, 4>((sv * inv * nw) * sg);
return;
}
float ss = 0.0f;
for (uint d = lane; d < p.dv; d += 32) {
float v = src[d];
ss = fma(v, v, ss);
}
const float inv = rsqrt(simd_sum(ss) / float(p.dv) + p.eps);
for (uint d = lane; d < p.dv; d += 32) {
const float n_val = src[d] * inv * ssm_norm[d];
const float g = z_ptr[d];
const float sg = g / (1.0f + precise::exp(-g));
dst[d] = OUT_T(n_val * sg);
}
}
template [[host_name("ssm_norm_gate_f")]] kernel void ssm_norm_gate_t<float>(
const device float *, const device float *, const device float *, device float *,
constant SsmNormGateParams &, uint2, uint);
template [[host_name("ssm_norm_gate_h")]] kernel void ssm_norm_gate_t<half>(
const device float *, const device float *, const device float *, device half *,
constant SsmNormGateParams &, uint2, uint);
[[max_total_threads_per_threadgroup(512)]]
kernel void ssm_norm_gate_h_pack_sme(
const device float *ssm_out [[buffer(0)]],
const device float *ssm_norm [[buffer(1)]],
const device float *qkvg [[buffer(2)]],
device uint *out_h [[buffer(3)]],
device uint *xp [[buffer(4)]],
constant SsmNormGateParams &p [[buffer(5)]],
uint2 tg [[threadgroup_position_in_grid]],
uint tid [[thread_index_in_threadgroup]],
uint sg [[simdgroup_index_in_threadgroup]],
uint lane [[thread_index_in_simdgroup]])
{
threadgroup uint tile[16][33];
const uint hv = tg.x;
const uint mb = tg.y;
const uint gr = mb * 16 + sg;
if (hv >= p.nv) return;
const bool ok = gr < p.t_len;
const uint n_vdv = p.nv * 128;
const uint k2_n = n_vdv / 2;
const uint k2_head = hv * 64;
uint p0 = 0u, p1 = 0u;
if (ok) {
const ulong o_base = ulong(gr) * n_vdv + ulong(hv) * 128;
const device float *src = ssm_out + o_base;
const device float *z_ptr = qkvg + ulong(gr) * p.qkvg_dim + p.qkv_dim + ulong(hv) * 128;
const uint d = lane * 4;
const float4 sv = *(const device float4 *)(src + d);
const float inv = rsqrt(simd_sum(dot(sv, sv)) * (1.0f / 128.0f) + p.eps);
const float4 nw = *(const device float4 *)(ssm_norm + d);
const float4 gv = *(const device float4 *)(z_ptr + d);
const float4 sgv = gv / (1.0f + precise::exp(-gv));
const half4 res = half4((sv * inv * nw) * sgv);
p0 = as_type<uint>(res.xy);
p1 = as_type<uint>(res.zw);
device uint *oh = out_h + ulong(gr) * k2_n + k2_head;
oh[2 * lane] = p0;
oh[2 * lane + 1] = p1;
}
const uint tr = tid & 15;
const uint tc = tid >> 4;
if (lane < 16) {
tile[sg][2 * lane] = p0;
tile[sg][2 * lane + 1] = p1;
}
threadgroup_barrier(mem_flags::mem_threadgroup);
xp[(ulong(mb) * k2_n + k2_head + tc) * 16 + tr] = tile[tr][tc];
threadgroup_barrier(mem_flags::mem_threadgroup);
if (lane >= 16) {
const uint l2 = lane - 16;
tile[sg][2 * l2] = p0;
tile[sg][2 * l2 + 1] = p1;
}
threadgroup_barrier(mem_flags::mem_threadgroup);
xp[(ulong(mb) * k2_n + k2_head + 32 + tc) * 16 + tr] = tile[tr][tc];
}
