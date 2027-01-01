// Non-macOS (Linux / Windows) stub for metal_bridge.h: pure ISO C (zero POSIX headers),
// keeping Linux builds linking ONLY libc.so.6 and enabling clean Windows builds.
#include <string.h>
#include "metal_bridge.h"

static const char bm_stub_msg[] = "Metal GPU backend is only available on macOS Apple Silicon";

uint64_t bm_last_error(uint8_t *buf, size_t len) {
    size_t n = strlen(bm_stub_msg);
    if (n > len) n = len;
    if (n > 0) memcpy(buf, bm_stub_msg, n);
    return (uint64_t)n;
}

int32_t  bm_device_open(uint64_t *a, uint64_t *b) { (void)a; (void)b; return -1; }
uint64_t bm_device_name(uint64_t d, uint8_t *b, size_t l) { (void)d; (void)b; (void)l; return 0; }
uint64_t bm_device_info(uint64_t d, uint32_t w) { (void)d; (void)w; return 0; }
int32_t  bm_map_file(uint64_t d, const uint8_t *p, size_t pl, uint64_t *o, uint64_t *fl) { (void)d; (void)p; (void)pl; (void)o; (void)fl; return -1; }
int32_t  bm_buffer_new(uint64_t d, uint64_t l, uint64_t *o) { (void)d; (void)l; (void)o; return -1; }
int32_t  bm_buffer_write(uint64_t b, uint64_t o, const uint8_t *s, size_t l) { (void)b; (void)o; (void)s; (void)l; return -1; }
int32_t  bm_buffer_read(uint64_t b, uint64_t o, uint8_t *d, size_t l) { (void)b; (void)o; (void)d; (void)l; return -1; }
int32_t  bm_buffer_copy(uint64_t d, uint64_t dof, uint64_t s, uint64_t sof, uint64_t l) { (void)d; (void)dof; (void)s; (void)sof; (void)l; return -1; }
int32_t  bm_buffer_zero(uint64_t b, uint64_t o, uint64_t l) { (void)b; (void)o; (void)l; return -1; }
int32_t  bm_library_new(uint64_t d, uint64_t *o) { (void)d; (void)o; return -1; }
int32_t  bm_pipeline_new(uint64_t d, uint64_t l, const uint8_t *n, size_t nl, const uint32_t *c, size_t nc, uint64_t *o) { (void)d; (void)l; (void)n; (void)nl; (void)c; (void)nc; (void)o; return -1; }
int32_t  bm_residency_new(uint64_t d, uint64_t q, const uint64_t *b, size_t n, uint64_t *o) { (void)d; (void)q; (void)b; (void)n; (void)o; return -1; }
int32_t  bm_cb_begin(uint64_t q, uint64_t *a, uint64_t *b) { (void)q; (void)a; (void)b; return -1; }
int32_t  bm_enc_pipeline(uint64_t e, uint64_t p) { (void)e; (void)p; return -1; }
int32_t  bm_enc_buffer(uint64_t e, uint32_t i, uint64_t b, uint64_t o) { (void)e; (void)i; (void)b; (void)o; return -1; }
int32_t  bm_enc_u32s(uint64_t e, uint32_t i, const uint32_t *s, size_t n) { (void)e; (void)i; (void)s; (void)n; return -1; }
int32_t  bm_enc_dispatch(uint64_t e, uint32_t a, uint32_t b, uint32_t c, uint32_t d, uint32_t f, uint32_t g) { (void)e; (void)a; (void)b; (void)c; (void)d; (void)f; (void)g; return -1; }
int32_t  bm_enc_barrier(uint64_t e) { (void)e; return -1; }
int32_t  bm_cb_commit(uint64_t c, uint64_t e) { (void)c; (void)e; return -1; }
int32_t  bm_cb_wait(uint64_t c, uint64_t *a, uint64_t *b) { (void)c; (void)a; (void)b; return -1; }
void     bm_release(uint64_t h) { (void)h; }
uint32_t bm_sme_available(void) { return 0; }
int32_t  bm_enc_het_begin(uint64_t q, uint64_t cb, uint64_t enc,
                          uint64_t gb, uint64_t wo, uint32_t rb, uint32_t gt,
                          uint64_t wb, uint64_t xo, uint64_t yo,
                          uint32_t nr, uint32_t ni, uint32_t nc,
                          uint32_t co, uint32_t ys, uint64_t *ocb, uint64_t *oe) {
    (void)q;(void)cb;(void)enc;(void)gb;(void)wo;(void)rb;(void)gt;(void)wb;(void)xo;(void)yo;(void)nr;(void)ni;(void)nc;(void)co;(void)ys;(void)ocb;(void)oe;
    return -1;
}
int32_t  bm_enc_het_end(uint64_t cb, uint64_t enc, uint64_t *oe) { (void)cb;(void)enc;(void)oe; return -1; }
int32_t  bm_cb_run_het(uint64_t cb, uint64_t enc, uint64_t *t0, uint64_t *t1) { (void)cb;(void)enc;(void)t0;(void)t1; return -1; }
void     bm_cb_abort(void) {}
int32_t  bm_archive_flush(void) { return 0; }
