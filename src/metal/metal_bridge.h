#pragma once
#include <stddef.h>
#include <stdint.h>

// Native Apple Silicon Metal bridge for blink.blood.
// All int32_t functions return 0 on success and negative on failure (message via bm_last_error).
// Object handles are retained Objective-C pointers encoded as uint64_t; free via bm_release.
uint64_t bm_last_error(uint8_t *buf, size_t len);
int32_t  bm_device_open(uint64_t *out_dev, uint64_t *out_queue);
uint64_t bm_device_name(uint64_t dev, uint8_t *buf, size_t len);
uint64_t bm_device_info(uint64_t dev, uint32_t what);
int32_t  bm_map_file(uint64_t dev, const uint8_t *path, size_t path_len, uint64_t *out_buf, uint64_t *out_file_len);
int32_t  bm_buffer_new(uint64_t dev, uint64_t len, uint64_t *out_buf);
int32_t  bm_buffer_write(uint64_t buf, uint64_t off, const uint8_t *src, size_t len);
int32_t  bm_buffer_read(uint64_t buf, uint64_t off, uint8_t *dst, size_t len);
int32_t  bm_buffer_copy(uint64_t dst, uint64_t doff, uint64_t src, uint64_t soff, uint64_t len);
int32_t  bm_buffer_zero(uint64_t buf, uint64_t off, uint64_t len);
int32_t  bm_library_new(uint64_t dev, uint64_t *out_lib);
int32_t  bm_pipeline_new(uint64_t dev, uint64_t lib, const uint8_t *name, size_t name_len,
                         const uint32_t *consts, size_t n_consts, uint64_t *out_pipe);
int32_t  bm_residency_new(uint64_t dev, uint64_t queue, const uint64_t *bufs, size_t n, uint64_t *out_set);
int32_t  bm_cb_begin(uint64_t queue, uint64_t *out_cb, uint64_t *out_enc);
int32_t  bm_enc_pipeline(uint64_t enc, uint64_t pipe);
int32_t  bm_enc_buffer(uint64_t enc, uint32_t index, uint64_t buf, uint64_t off);
int32_t  bm_enc_u32s(uint64_t enc, uint32_t index, const uint32_t *src, size_t n);
int32_t  bm_enc_dispatch(uint64_t enc, uint32_t gx, uint32_t gy, uint32_t gz,
                         uint32_t tx, uint32_t ty, uint32_t tz);
int32_t  bm_enc_barrier(uint64_t enc);
int32_t  bm_cb_commit(uint64_t cb, uint64_t enc);
int32_t  bm_cb_wait(uint64_t cb, uint64_t *out_gpu_start_ns, uint64_t *out_gpu_end_ns);
void     bm_release(uint64_t handle);
uint32_t bm_sme_available(void);
int32_t  bm_enc_het_begin(uint64_t queue, uint64_t cb, uint64_t enc,
                          uint64_t gguf_buf, uint64_t w_off, uint32_t row_bytes, uint32_t ggml_type,
                          uint64_t work_buf, uint64_t xp_off, uint64_t y_off,
                          uint32_t n_rows, uint32_t n_in, uint32_t n_out_cpu,
                          uint32_t y_col_off, uint32_t y_stride, uint64_t *out_cb, uint64_t *out_enc);
int32_t  bm_enc_het_end(uint64_t cb, uint64_t enc, uint64_t *out_enc);
int32_t  bm_cb_run_het(uint64_t cb, uint64_t enc, uint64_t *out_gpu_start_ns, uint64_t *out_gpu_end_ns);
void     bm_cb_abort(void);
int32_t  bm_archive_flush(void);
