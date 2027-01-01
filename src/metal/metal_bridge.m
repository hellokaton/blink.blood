// Native Apple Silicon Metal bridge for blink.blood (macOS only).
// Uses zero-copy mmap -> newBufferWithBytesNoCopy for unified memory weights,
// C23 #embed for self-contained MSL shaders, content-addressed MTLBinaryArchive
// PSO disk cache (~/.cache/blink/metal/, atomic rename, zero network),
// zero-ARC __unsafe_unretained + commandBufferWithUnretainedReferences hot paths,
// cached MTLSharedEvent IMPs, and concurrent compute encoders.
#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <dispatch/dispatch.h>
#include <errno.h>
#include <fcntl.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
#include "metal_bridge.h"

#define BM_MAX_HET_JOBS 512u

static const char bm_msl[] = {
#embed "kernels.metal"
    , '\n',
#embed "deltanet.metal"
    , 0
};

static _Thread_local char bm_err[2048];

static int32_t bm_fail(const char *msg) {
    strlcpy(bm_err, msg ? msg : "unknown Metal error", sizeof bm_err);
    return -1;
}

static int32_t bm_fail_ns(NSError *e, const char *fb) {
    @autoreleasepool {
        return bm_fail(e ? e.localizedDescription.UTF8String : fb);
    }
}

static inline uint64_t bm_keep(id o) {
    return (uint64_t)(uintptr_t)(__bridge_retained void *)o;
}

#define BM_OBJ(T, h) ((__bridge T)(void *)(uintptr_t)(h))

// ---------------------------------------------------------------------------
// Local offline MTLBinaryArchive AOT pipeline cache (0 network symbols)
// ---------------------------------------------------------------------------
static id<MTLBinaryArchive> g_bin_archive = nil;
static NSString *g_bin_archive_path = nil;
static BOOL g_bin_archive_loaded = NO;
static _Atomic int g_bin_archive_dirty = 0;
static uint64_t g_bin_archive_dev_h = 0;
static _Atomic uint64_t g_archive_tmp_seq = 0;

static dispatch_semaphore_t bm_archive_sem(void) {
    static dispatch_once_t once;
    static dispatch_semaphore_t sem;
    dispatch_once(&once, ^{ sem = dispatch_semaphore_create(1); });
    return sem;
}

// Process-wide serialization of command buffer + heterogeneous SME2/AMX execution
// so concurrent blink_decide calls on independent handles never clobber g_het_* state.
static dispatch_semaphore_t bm_cb_sem(void) {
    static dispatch_once_t once;
    static dispatch_semaphore_t sem;
    dispatch_once(&once, ^{ sem = dispatch_semaphore_create(1); });
    return sem;
}
static _Thread_local int t_cb_locked = 0;
static uint64_t g_live_cb = 0;
static uint64_t g_live_enc = 0;
static uint32_t g_n_het_jobs = 0;

static inline void bm_cb_lock(void) {
    if (!t_cb_locked) {
        dispatch_semaphore_wait(bm_cb_sem(), DISPATCH_TIME_FOREVER);
        t_cb_locked = 1;
    }
}

static inline void bm_cb_unlock(void) {
    if (t_cb_locked) {
        t_cb_locked = 0;
        dispatch_semaphore_signal(bm_cb_sem());
    }
}

void bm_cb_abort(void) {
    if (!t_cb_locked) return;
    if (g_live_enc) {
        id<MTLComputeCommandEncoder> e = (__bridge_transfer id<MTLComputeCommandEncoder>)(void *)(uintptr_t)g_live_enc;
        g_live_enc = 0;
        [e endEncoding];
    }
    if (g_live_cb) {
        id<MTLCommandBuffer> c = (__bridge_transfer id<MTLCommandBuffer>)(void *)(uintptr_t)g_live_cb;
        g_live_cb = 0;
        (void)c;
    }
    g_n_het_jobs = 0;
    bm_cb_unlock();
}

static uint64_t bm_fnv1a_update(uint64_t h, const void *data, size_t len) {
    const uint8_t *p = (const uint8_t *)data;
    for (size_t i = 0; i < len; i++) {
        h ^= (uint64_t)p[i];
        h *= 1099511628211ULL;
    }
    return h;
}

static NSString *bm_resolve_cache_dir(void) {
    NSFileManager *fm = [NSFileManager defaultManager];
    const char *env_dir = getenv("BLINK_METAL_CACHE_DIR");
    if (env_dir && env_dir[0] != '\0') {
        NSString *p = [NSString stringWithUTF8String:env_dir];
        if ([fm createDirectoryAtPath:p withIntermediateDirectories:YES attributes:nil error:nil]) {
            return p;
        }
    }
    const char *home = getenv("HOME");
    if (home && home[0] != '\0') {
        NSString *p = [[NSString stringWithUTF8String:home] stringByAppendingPathComponent:@".cache/blink/metal"];
        if ([fm createDirectoryAtPath:p withIntermediateDirectories:YES attributes:nil error:nil]) {
            return p;
        }
    }
    const char *tmp = getenv("TMPDIR");
    if (tmp && tmp[0] != '\0') return [NSString stringWithUTF8String:tmp];
    return @"/tmp";
}

static void bm_archive_init_for_device(uint64_t dev_h, id<MTLDevice> d) {
    dispatch_semaphore_t sem = bm_archive_sem();
    dispatch_semaphore_wait(sem, DISPATCH_TIME_FOREVER);
    const char *no_cache = getenv("BLINK_METAL_NO_CACHE");
    if (no_cache && no_cache[0] == '1') {
        g_bin_archive = nil;
        g_bin_archive_path = nil;
        g_bin_archive_loaded = NO;
        atomic_store_explicit(&g_bin_archive_dirty, 0, memory_order_release);
        g_bin_archive_dev_h = 0;
        dispatch_semaphore_signal(sem);
        return;
    }
    if (g_bin_archive && g_bin_archive_dev_h == dev_h) {
        dispatch_semaphore_signal(sem);
        return;
    }

    // 128-bit content hash over embedded MSL + Metal device name + macOS version
    uint64_t h1 = 14695981039346656037ULL;
    uint64_t h2 = 0x9e3779b97f4a7c15ULL;
    size_t msl_len = sizeof(bm_msl) - 1;
    h1 = bm_fnv1a_update(h1, bm_msl, msl_len);
    h2 = bm_fnv1a_update(h2, &msl_len, sizeof(msl_len));
    h2 = bm_fnv1a_update(h2, bm_msl, msl_len);
    const char *dname = d.name ? d.name.UTF8String : "unknown";
    size_t dlen = strlen(dname);
    h1 = bm_fnv1a_update(h1, dname, dlen);
    h2 = bm_fnv1a_update(h2, dname, dlen);
    NSString *osver = NSProcessInfo.processInfo.operatingSystemVersionString;
    if (osver) {
        const char *os_s = osver.UTF8String;
        if (os_s) {
            size_t olen = strlen(os_s);
            h1 = bm_fnv1a_update(h1, os_s, olen);
            h2 = bm_fnv1a_update(h2, os_s, olen);
        }
    }

    NSString *dir_ns = bm_resolve_cache_dir();
    NSString *fname = [NSString stringWithFormat:@"blink_pso_%016llx%016llx.binarc",
                       (unsigned long long)h1, (unsigned long long)h2];
    NSString *full_path = [dir_ns stringByAppendingPathComponent:fname];

    g_bin_archive_path = full_path;
    g_bin_archive_dev_h = dev_h;
    g_bin_archive_loaded = NO;
    atomic_store_explicit(&g_bin_archive_dirty, 0, memory_order_release);

    MTLBinaryArchiveDescriptor *desc = [MTLBinaryArchiveDescriptor new];
    NSError *err = nil;
    struct stat st;
    if (stat(full_path.UTF8String, &st) == 0 && st.st_size > 0) {
        desc.url = [NSURL fileURLWithPath:full_path];
        g_bin_archive = [d newBinaryArchiveWithDescriptor:desc error:&err];
        if (g_bin_archive) {
            g_bin_archive_loaded = YES;
            dispatch_semaphore_signal(sem);
            return;
        }
    }
    desc.url = nil;
    err = nil;
    g_bin_archive = [d newBinaryArchiveWithDescriptor:desc error:&err];
    dispatch_semaphore_signal(sem);
}

int32_t bm_archive_flush(void) {
    dispatch_semaphore_t sem = bm_archive_sem();
    dispatch_semaphore_wait(sem, DISPATCH_TIME_FOREVER);
    if (!g_bin_archive || !atomic_load_explicit(&g_bin_archive_dirty, memory_order_acquire) || !g_bin_archive_path) {
        dispatch_semaphore_signal(sem);
        return 0;
    }
    @autoreleasepool {
        uint64_t seq = atomic_fetch_add_explicit(&g_archive_tmp_seq, 1, memory_order_relaxed);
        NSString *tmp_path = [NSString stringWithFormat:@"%@.tmp.%d.%llu", g_bin_archive_path, (int)getpid(), (unsigned long long)seq];
        NSURL *tmp_url = [NSURL fileURLWithPath:tmp_path];
        NSError *err = nil;
        BOOL ok = [g_bin_archive serializeToURL:tmp_url error:&err];
        if (!ok) {
            unlink(tmp_path.UTF8String);
            atomic_store_explicit(&g_bin_archive_dirty, 0, memory_order_release);
            dispatch_semaphore_signal(sem);
            return 0;
        }
        if (rename(tmp_path.UTF8String, g_bin_archive_path.UTF8String) != 0) {
            unlink(tmp_path.UTF8String);
            atomic_store_explicit(&g_bin_archive_dirty, 0, memory_order_release);
            dispatch_semaphore_signal(sem);
            return 0;
        }
        atomic_store_explicit(&g_bin_archive_dirty, 0, memory_order_release);
        g_bin_archive_loaded = YES;
    }
    dispatch_semaphore_signal(sem);
    return 0;
}

uint64_t bm_last_error(uint8_t *buf, size_t len) {
    size_t n = strlen(bm_err);
    if (n > len) n = len;
    if (n > 0) memcpy(buf, bm_err, n);
    return (uint64_t)n;
}

int32_t bm_device_open(uint64_t *out_dev, uint64_t *out_queue) {
    @autoreleasepool {
        id<MTLDevice> d = MTLCreateSystemDefaultDevice();
        if (!d) return bm_fail("no Metal device available");
        id<MTLCommandQueue> q = [d newCommandQueueWithMaxCommandBufferCount:512];
        if (!q) return bm_fail("failed to create Metal command queue");
        *out_dev = bm_keep(d);
        *out_queue = bm_keep(q);
        return 0;
    }
}

uint64_t bm_device_name(uint64_t dev, uint8_t *buf, size_t len) {
    @autoreleasepool {
        __unsafe_unretained id<MTLDevice> d = BM_OBJ(id<MTLDevice>, dev);
        if (!d || !d.name) return 0;
        const char *s = d.name.UTF8String;
        if (!s) return 0;
        size_t n = strlen(s);
        if (n > len) n = len;
        if (n > 0) memcpy(buf, s, n);
        return (uint64_t)n;
    }
}

uint64_t bm_device_info(uint64_t dev, uint32_t what) {
    __unsafe_unretained id<MTLDevice> d = BM_OBJ(id<MTLDevice>, dev);
    if (!d) return 0;
    switch (what) {
        case 0: return (uint64_t)d.maxBufferLength;
        case 1: return (uint64_t)d.recommendedMaxWorkingSetSize;
        case 2: return (uint64_t)d.currentAllocatedSize;
        case 3: return (uint64_t)([d supportsFamily:MTLGPUFamilyApple9] ? 1 : 0);
        case 4: return (uint64_t)(d.hasUnifiedMemory ? 1 : 0);
        case 5: return (uint64_t)getpagesize();
        default: return 0;
    }
}

int32_t bm_map_file(uint64_t dev, const uint8_t *path, size_t path_len,
                    uint64_t *out_buf, uint64_t *out_file_len) {
    @autoreleasepool {
        char p[4096];
        if (path_len == 0 || path_len >= sizeof p) return bm_fail("invalid model path length");
        memcpy(p, path, path_len);
        p[path_len] = 0;
        int fd = open(p, O_RDONLY | O_CLOEXEC);
        if (fd < 0) return bm_fail(strerror(errno));
        struct stat st;
        if (fstat(fd, &st) != 0 || st.st_size <= 0) {
            close(fd);
            return bm_fail("cannot stat model file");
        }
        size_t page = (size_t)getpagesize();
        size_t map_len = ((size_t)st.st_size + page - 1) & ~(page - 1);
        void *m = mmap(NULL, map_len, PROT_READ, MAP_SHARED, fd, 0);
        close(fd);
        if (m == MAP_FAILED) return bm_fail(strerror(errno));
        id<MTLBuffer> b = [BM_OBJ(id<MTLDevice>, dev)
            newBufferWithBytesNoCopy:m
                              length:map_len
                             options:MTLResourceStorageModeShared
                         deallocator:^(void *ptr, NSUInteger len) { munmap(ptr, len); }];
        if (!b) {
            munmap(m, map_len);
            return bm_fail("newBufferWithBytesNoCopy failed");
        }
        *out_buf = bm_keep(b);
        *out_file_len = (uint64_t)st.st_size;
        return 0;
    }
}

int32_t bm_buffer_new(uint64_t dev, uint64_t len, uint64_t *out_buf) {
    @autoreleasepool {
        uint64_t alloc_len = len > 0 ? len : 16;
        id<MTLBuffer> b = [BM_OBJ(id<MTLDevice>, dev)
            newBufferWithLength:(NSUInteger)alloc_len
                        options:MTLResourceStorageModeShared];
        if (!b) return bm_fail("newBufferWithLength failed");
        *out_buf = bm_keep(b);
        return 0;
    }
}

// Hot-path buffer helpers: __unsafe_unretained -> ZERO objc_retain/objc_release!
int32_t bm_buffer_write(uint64_t buf, uint64_t off, const uint8_t *src, size_t len) {
    __unsafe_unretained id<MTLBuffer> b = BM_OBJ(id<MTLBuffer>, buf);
    if (!b || off > b.length || len > b.length - off) return bm_fail("buffer write out of range");
    if (len > 0) memcpy((uint8_t *)b.contents + off, src, len);
    return 0;
}

int32_t bm_buffer_read(uint64_t buf, uint64_t off, uint8_t *dst, size_t len) {
    __unsafe_unretained id<MTLBuffer> b = BM_OBJ(id<MTLBuffer>, buf);
    if (!b || off > b.length || len > b.length - off) return bm_fail("buffer read out of range");
    if (len > 0) memcpy(dst, (const uint8_t *)b.contents + off, len);
    return 0;
}

int32_t bm_buffer_copy(uint64_t dst, uint64_t doff, uint64_t src, uint64_t soff, uint64_t len) {
    __unsafe_unretained id<MTLBuffer> d = BM_OBJ(id<MTLBuffer>, dst);
    __unsafe_unretained id<MTLBuffer> s = BM_OBJ(id<MTLBuffer>, src);
    if (!d || !s) return bm_fail("null buffer in copy");
    if (doff > d.length || len > d.length - doff) return bm_fail("buffer copy dst out of range");
    if (soff > s.length || len > s.length - soff) return bm_fail("buffer copy src out of range");
    if (len > 0) memmove((uint8_t *)d.contents + doff, (const uint8_t *)s.contents + soff, (size_t)len);
    return 0;
}

int32_t bm_buffer_zero(uint64_t buf, uint64_t off, uint64_t len) {
    __unsafe_unretained id<MTLBuffer> b = BM_OBJ(id<MTLBuffer>, buf);
    if (!b || off > b.length || len > b.length - off) return bm_fail("buffer zero out of range");
    if (len > 0) memset((uint8_t *)b.contents + off, 0, (size_t)len);
    return 0;
}

int32_t bm_library_new(uint64_t dev, uint64_t *out_lib) {
    @autoreleasepool {
        __unsafe_unretained id<MTLDevice> d = BM_OBJ(id<MTLDevice>, dev);
        if (!d) return bm_fail("null Metal device");
        bm_archive_init_for_device(dev, d);
        NSError *e = nil;
        MTLCompileOptions *o = [MTLCompileOptions new];
        o.languageVersion = MTLLanguageVersion3_2;
        id<MTLLibrary> l = [d newLibraryWithSource:@(bm_msl)
                                           options:o
                                             error:&e];
        if (!l) return bm_fail_ns(e, "Metal shader compilation failed");
        *out_lib = bm_keep(l);
        return 0;
    }
}

int32_t bm_pipeline_new(uint64_t dev, uint64_t lib, const uint8_t *name, size_t name_len,
                        const uint32_t *consts, size_t n_consts, uint64_t *out_pipe) {
    @autoreleasepool {
        __unsafe_unretained id<MTLDevice> d = BM_OBJ(id<MTLDevice>, dev);
        __unsafe_unretained id<MTLLibrary> l = BM_OBJ(id<MTLLibrary>, lib);
        NSError *e = nil;
        NSString *s = [[NSString alloc] initWithBytes:name length:name_len encoding:NSUTF8StringEncoding];
        id<MTLFunction> f = nil;
        if (n_consts > 0) {
            MTLFunctionConstantValues *v = [MTLFunctionConstantValues new];
            for (size_t i = 0; i < n_consts; i++) {
                [v setConstantValue:&consts[i] type:MTLDataTypeUInt atIndex:i];
            }
            f = [l newFunctionWithName:s constantValues:v error:&e];
        } else {
            f = [l newFunctionWithName:s];
        }
        if (!f) return bm_fail_ns(e, "Metal kernel function not found");

        id<MTLComputePipelineState> p = nil;
        dispatch_semaphore_t sem = bm_archive_sem();
        dispatch_semaphore_wait(sem, DISPATCH_TIME_FOREVER);
        if (g_bin_archive && g_bin_archive_dev_h == dev) {
            MTLComputePipelineDescriptor *desc = [MTLComputePipelineDescriptor new];
            desc.computeFunction = f;
            desc.binaryArchives = @[g_bin_archive];
            if (g_bin_archive_loaded) {
                NSError *miss_err = nil;
                p = [d newComputePipelineStateWithDescriptor:desc
                                                     options:MTLPipelineOptionFailOnBinaryArchiveMiss
                                                  reflection:nil
                                                       error:&miss_err];
            }
            if (!p) {
                p = [d newComputePipelineStateWithDescriptor:desc
                                                     options:MTLPipelineOptionNone
                                                  reflection:nil
                                                       error:&e];
                if (p) {
                    [g_bin_archive addComputePipelineFunctionsWithDescriptor:desc error:nil];
                    atomic_store_explicit(&g_bin_archive_dirty, 1, memory_order_release);
                }
            }
        } else {
            p = [d newComputePipelineStateWithFunction:f error:&e];
        }
        dispatch_semaphore_signal(sem);
        if (!p) return bm_fail_ns(e, "Metal pipeline creation failed");
        *out_pipe = bm_keep(p);
        return 0;
    }
}

int32_t bm_residency_new(uint64_t dev, uint64_t queue, const uint64_t *bufs, size_t n, uint64_t *out_set) {
    @autoreleasepool {
        if (@available(macOS 15.0, *)) {
            NSError *e = nil;
            MTLResidencySetDescriptor *d = [MTLResidencySetDescriptor new];
            d.initialCapacity = n > 0 ? n : 1;
            id<MTLResidencySet> s = [BM_OBJ(id<MTLDevice>, dev)
                newResidencySetWithDescriptor:d
                                        error:&e];
            if (!s) return bm_fail_ns(e, "residency set creation failed");
            for (size_t i = 0; i < n; i++) {
                [s addAllocation:BM_OBJ(id<MTLBuffer>, bufs[i])];
            }
            [s commit];
            [s requestResidency];
            [BM_OBJ(id<MTLCommandQueue>, queue) addResidencySet:s];
            *out_set = bm_keep(s);
            return 0;
        }
        *out_set = 0;
        return 0;
    }
}

// Hot-path command buffer & encoder helpers: no @autoreleasepool, unretained references,
// __unsafe_unretained locals -> minimal ObjC overhead.
int32_t bm_cb_begin(uint64_t queue, uint64_t *out_cb, uint64_t *out_enc) {
    if (__builtin_expect(atomic_load_explicit(&g_bin_archive_dirty, memory_order_acquire) != 0, 0)) {
        bm_archive_flush();
    }
    bm_cb_lock();
    g_n_het_jobs = 0;
    g_live_cb = 0;
    g_live_enc = 0;
    __unsafe_unretained id<MTLCommandQueue> q = BM_OBJ(id<MTLCommandQueue>, queue);
    id<MTLCommandBuffer> cb = [q commandBufferWithUnretainedReferences];
    if (__builtin_expect(!cb, 0)) { bm_cb_abort(); return bm_fail("failed to create command buffer"); }
    id<MTLComputeCommandEncoder> e = [cb computeCommandEncoderWithDispatchType:MTLDispatchTypeConcurrent];
    if (__builtin_expect(!e, 0)) {
        g_live_cb = bm_keep(cb);
        bm_cb_abort();
        return bm_fail("failed to create compute encoder");
    }
    *out_cb = bm_keep(cb);
    *out_enc = bm_keep(e);
    g_live_cb = *out_cb;
    g_live_enc = *out_enc;
    return 0;
}

int32_t bm_enc_pipeline(uint64_t enc, uint64_t pipe) {
    [BM_OBJ(id<MTLComputeCommandEncoder>, enc)
        setComputePipelineState:BM_OBJ(id<MTLComputePipelineState>, pipe)];
    return 0;
}

int32_t bm_enc_buffer(uint64_t enc, uint32_t index, uint64_t buf, uint64_t off) {
    __unsafe_unretained id<MTLBuffer> b = BM_OBJ(id<MTLBuffer>, buf);
    if (__builtin_expect(!b || off >= b.length || index > 30, 0)) { bm_cb_abort(); return bm_fail("invalid buffer binding"); }
    [BM_OBJ(id<MTLComputeCommandEncoder>, enc) setBuffer:b offset:(NSUInteger)off atIndex:index];
    return 0;
}

int32_t bm_enc_u32s(uint64_t enc, uint32_t index, const uint32_t *src, size_t n) {
    if (__builtin_expect(n == 0 || n > 1024 || index > 30, 0)) { bm_cb_abort(); return bm_fail("invalid u32 params binding"); }
    [BM_OBJ(id<MTLComputeCommandEncoder>, enc) setBytes:src length:n * sizeof(uint32_t) atIndex:index];
    return 0;
}

int32_t bm_enc_dispatch(uint64_t enc, uint32_t gx, uint32_t gy, uint32_t gz,
                        uint32_t tx, uint32_t ty, uint32_t tz) {
    [BM_OBJ(id<MTLComputeCommandEncoder>, enc)
         dispatchThreadgroups:MTLSizeMake(gx, gy, gz)
        threadsPerThreadgroup:MTLSizeMake(tx, ty, tz)];
    return 0;
}

int32_t bm_enc_barrier(uint64_t enc) {
    [BM_OBJ(id<MTLComputeCommandEncoder>, enc) memoryBarrierWithScope:MTLBarrierScopeBuffers];
    return 0;
}

int32_t bm_cb_commit(uint64_t cb, uint64_t enc) {
    id<MTLComputeCommandEncoder> e = (__bridge_transfer id<MTLComputeCommandEncoder>)(void *)(uintptr_t)enc;
    g_live_enc = 0;
    [e endEncoding];
    [BM_OBJ(id<MTLCommandBuffer>, cb) commit];
    return 0;
}

int32_t bm_cb_wait(uint64_t cb, uint64_t *out_gpu_start_ns, uint64_t *out_gpu_end_ns) {
    id<MTLCommandBuffer> c = (__bridge_transfer id<MTLCommandBuffer>)(void *)(uintptr_t)cb;
    g_live_cb = 0;
    [c waitUntilCompleted];
    *out_gpu_start_ns = (uint64_t)(c.GPUStartTime * 1e9);
    *out_gpu_end_ns = (uint64_t)(c.GPUEndTime * 1e9);
    if (__builtin_expect(c.status != MTLCommandBufferStatusCompleted, 0)) {
        bm_cb_unlock();
        return bm_fail_ns(c.error, "Metal command buffer execution failed");
    }
    bm_cb_unlock();
    return 0;
}

void bm_release(uint64_t handle) {
    if (handle) {
        id o = (__bridge_transfer id)(void *)(uintptr_t)handle;
        (void)o;
    }
}

extern void bm_sme_batch_start(uint32_t n_jobs, const uint8_t *const *w_ptrs, const size_t *row_bytes,
                               const uint32_t *ggml_types, const uint32_t *n_ins, const uint32_t *n_out_cpus);
extern uint64_t bm_sme_run_job_ring(uint64_t base_strip_idx, const __fp16 *xp_half, float *y_f32,
                                    uint32_t n_rows, uint32_t n_in, uint32_t n_out_cpu,
                                    uint32_t y_col_off, uint32_t y_stride, uint32_t reuse_xp);
extern void bm_sme_batch_end(void);

typedef struct {
    uint64_t sig_val;
    uint64_t wait_val;
    const uint8_t *w_ptr;
    size_t row_bytes;
    uint32_t ggml_type;
    const __fp16 *xp_ptr;
    float *y_ptr;
    uint32_t n_rows;
    uint32_t n_in;
    uint32_t n_out_cpu;
    uint32_t y_col_off;
    uint32_t y_stride;
} BmHetJob;

typedef uint64_t (*BmGetSigFn)(id, SEL);
typedef void (*BmSetSigFn)(id, SEL, uint64_t);

static id<MTLSharedEvent> g_het_ev = nil;
static BmGetSigFn g_get_sig = NULL;
static BmSetSigFn g_set_sig = NULL;
static SEL g_sel_get_sig = NULL;
static SEL g_sel_set_sig = NULL;
static uint64_t g_het_queue_h = 0;
static uint64_t g_het_seq = 0;
static BmHetJob g_het_jobs[BM_MAX_HET_JOBS];

int32_t bm_enc_het_begin(uint64_t queue_h, uint64_t cb_h, uint64_t enc_h,
                         uint64_t gguf_buf, uint64_t w_off, uint32_t row_bytes, uint32_t ggml_type,
                         uint64_t work_buf, uint64_t xp_off, uint64_t y_off,
                         uint32_t n_rows, uint32_t n_in, uint32_t n_out_cpu,
                         uint32_t y_col_off, uint32_t y_stride, uint64_t *out_cb, uint64_t *out_enc) {
    __unsafe_unretained id<MTLCommandQueue> q = BM_OBJ(id<MTLCommandQueue>, queue_h);
    __unsafe_unretained id<MTLCommandBuffer> cb = BM_OBJ(id<MTLCommandBuffer>, cb_h);
    __unsafe_unretained id<MTLBuffer> gb = BM_OBJ(id<MTLBuffer>, gguf_buf);
    __unsafe_unretained id<MTLBuffer> wb = BM_OBJ(id<MTLBuffer>, work_buf);
    if (__builtin_expect(!q || !cb || !enc_h || !gb || !wb || g_n_het_jobs >= BM_MAX_HET_JOBS, 0)) {
        bm_cb_abort();
        return bm_fail("invalid het_begin state");
    }
    if (__builtin_expect(!g_het_ev || g_het_queue_h != queue_h, 0)) {
        g_het_ev = [q.device newSharedEvent];
        g_het_queue_h = queue_h;
        g_het_seq = 0;
        g_het_ev.signaledValue = 0;
        g_sel_get_sig = @selector(signaledValue);
        g_sel_set_sig = @selector(setSignaledValue:);
        g_get_sig = (BmGetSigFn)[(NSObject *)g_het_ev methodForSelector:g_sel_get_sig];
        g_set_sig = (BmSetSigFn)[(NSObject *)g_het_ev methodForSelector:g_sel_set_sig];
    }
    if (xp_off == UINT64_MAX) {
        if (__builtin_expect(g_n_het_jobs == 0, 0)) { bm_cb_abort(); return bm_fail("chained het job without preceding job"); }
        uint64_t wait_val = ++g_het_seq;
        BmHetJob *j = &g_het_jobs[g_n_het_jobs++];
        j->sig_val = 0;
        j->wait_val = wait_val;
        j->w_ptr = (const uint8_t *)gb.contents + w_off;
        j->row_bytes = (size_t)row_bytes;
        j->ggml_type = ggml_type;
        j->xp_ptr = g_het_jobs[g_n_het_jobs - 2].xp_ptr;
        j->y_ptr = (float *)((uint8_t *)wb.contents + y_off);
        j->n_rows = n_rows;
        j->n_in = n_in;
        j->n_out_cpu = n_out_cpu;
        j->y_col_off = y_col_off;
        j->y_stride = y_stride;
        *out_cb = cb_h;
        *out_enc = enc_h;
        return 0;
    }
    id<MTLComputeCommandEncoder> e = (__bridge_transfer id<MTLComputeCommandEncoder>)(void *)(uintptr_t)enc_h;
    g_live_enc = 0;
    [e endEncoding];
    uint64_t sig_val = ++g_het_seq;
    uint64_t wait_val = ++g_het_seq;
    [cb encodeSignalEvent:g_het_ev value:sig_val];

    BmHetJob *j = &g_het_jobs[g_n_het_jobs++];
    j->sig_val = sig_val;
    j->wait_val = wait_val;
    j->w_ptr = (const uint8_t *)gb.contents + w_off;
    j->row_bytes = (size_t)row_bytes;
    j->ggml_type = ggml_type;
    j->xp_ptr = (const __fp16 *)((const uint8_t *)wb.contents + xp_off);
    j->y_ptr = (float *)((uint8_t *)wb.contents + y_off);
    j->n_rows = n_rows;
    j->n_in = n_in;
    j->n_out_cpu = n_out_cpu;
    j->y_col_off = y_col_off;
    j->y_stride = y_stride;

    id<MTLComputeCommandEncoder> ne = [cb computeCommandEncoderWithDispatchType:MTLDispatchTypeConcurrent];
    if (__builtin_expect(!ne, 0)) { bm_cb_abort(); return bm_fail("failed to reopen compute encoder"); }
    *out_cb = cb_h;
    *out_enc = bm_keep(ne);
    g_live_enc = *out_enc;
    return 0;
}

int32_t bm_enc_het_end(uint64_t cb_h, uint64_t enc_h, uint64_t *out_enc) {
    __unsafe_unretained id<MTLCommandBuffer> cb = BM_OBJ(id<MTLCommandBuffer>, cb_h);
    id<MTLComputeCommandEncoder> e = (__bridge_transfer id<MTLComputeCommandEncoder>)(void *)(uintptr_t)enc_h;
    g_live_enc = 0;
    if (__builtin_expect(!cb || !e || g_n_het_jobs == 0 || !g_het_ev, 0)) {
        if (e) [e endEncoding];
        bm_cb_abort();
        return bm_fail("invalid het_end state");
    }
    [e endEncoding];
    [cb encodeWaitForEvent:g_het_ev value:g_het_jobs[g_n_het_jobs - 1].wait_val];
    id<MTLComputeCommandEncoder> ne = [cb computeCommandEncoderWithDispatchType:MTLDispatchTypeConcurrent];
    if (__builtin_expect(!ne, 0)) { bm_cb_abort(); return bm_fail("failed to reopen compute encoder"); }
    *out_enc = bm_keep(ne);
    g_live_enc = *out_enc;
    return 0;
}

int32_t bm_cb_run_het(uint64_t cb_h, uint64_t enc_h, uint64_t *out_gpu_start_ns, uint64_t *out_gpu_end_ns) {
    id<MTLComputeCommandEncoder> e = (__bridge_transfer id<MTLComputeCommandEncoder>)(void *)(uintptr_t)enc_h;
    g_live_enc = 0;
    [e endEncoding];
    id<MTLCommandBuffer> c = (__bridge_transfer id<MTLCommandBuffer>)(void *)(uintptr_t)cb_h;
    g_live_cb = 0;
    [c commit];

    uint32_t n = g_n_het_jobs;
    g_n_het_jobs = 0;
    if (n > 0) {
        const uint8_t *w_ptrs[BM_MAX_HET_JOBS];
        size_t rbs[BM_MAX_HET_JOBS];
        uint32_t types[BM_MAX_HET_JOBS], n_ins[BM_MAX_HET_JOBS], n_outs[BM_MAX_HET_JOBS];
        for (uint32_t i = 0; i < n; i++) {
            w_ptrs[i] = g_het_jobs[i].w_ptr;
            rbs[i] = g_het_jobs[i].row_bytes;
            types[i] = g_het_jobs[i].ggml_type;
            n_ins[i] = g_het_jobs[i].n_in;
            n_outs[i] = g_het_jobs[i].n_out_cpu;
        }
        bm_sme_batch_start(n, w_ptrs, rbs, types, n_ins, n_outs);
        uint64_t strip_idx = 0;
        int aborted = 0;
        id<MTLSharedEvent> ev = g_het_ev;
        BmGetSigFn get_sig = g_get_sig;
        BmSetSigFn set_sig = g_set_sig;
        SEL sel_get = g_sel_get_sig;
        SEL sel_set = g_sel_set_sig;

        for (uint32_t i = 0; i < n; i++) {
            const BmHetJob *j = &g_het_jobs[i];
            if (j->sig_val != 0) {
                uint32_t spin = 0;
                while (get_sig(ev, sel_get) < j->sig_val) {
                    if ((++spin & 127u) == 0u) {
                        MTLCommandBufferStatus st = c.status;
                        if (st == MTLCommandBufferStatusError || st == MTLCommandBufferStatusCompleted) {
                            aborted = 1;
                            break;
                        }
                    }
                    __asm__ volatile("yield");
                }
                if (aborted) break;
            }
            strip_idx = bm_sme_run_job_ring(strip_idx, j->xp_ptr, j->y_ptr, j->n_rows, j->n_in, j->n_out_cpu, j->y_col_off, j->y_stride, j->sig_val == 0 ? 1u : 0u);
            if (__builtin_expect(strip_idx == UINT64_MAX, 0)) {
                aborted = 1;
                break;
            }
            set_sig(ev, sel_set, j->wait_val);
        }
        if (aborted) {
            set_sig(ev, sel_set, g_het_seq);
        }
        bm_sme_batch_end();

        [c waitUntilCompleted];
        *out_gpu_start_ns = (uint64_t)(c.GPUStartTime * 1e9);
        *out_gpu_end_ns = (uint64_t)(c.GPUEndTime * 1e9);
        if (__builtin_expect(c.status != MTLCommandBufferStatusCompleted || aborted, 0)) {
            g_het_ev = nil;
            g_get_sig = NULL;
            g_set_sig = NULL;
            g_het_queue_h = 0;
            g_het_seq = 0;
            bm_cb_unlock();
            return bm_fail_ns(c.error, "Metal heterogeneous command buffer execution failed");
        }
        bm_cb_unlock();
        return 0;
    }

    [c waitUntilCompleted];
    *out_gpu_start_ns = (uint64_t)(c.GPUStartTime * 1e9);
    *out_gpu_end_ns = (uint64_t)(c.GPUEndTime * 1e9);
    if (__builtin_expect(c.status != MTLCommandBufferStatusCompleted, 0)) {
        bm_cb_unlock();
        return bm_fail_ns(c.error, "Metal command buffer execution failed");
    }
    bm_cb_unlock();
    return 0;
}
