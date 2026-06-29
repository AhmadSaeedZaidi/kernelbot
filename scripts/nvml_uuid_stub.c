#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

typedef struct nvmlDevice_st *nvmlDevice_t;
typedef unsigned int nvmlReturn_t;

#define NVML_SUCCESS                0
#define NVML_ERROR_UNINITIALIZED    1
#define NVML_ERROR_INVALID_ARGUMENT 2

#define NVML_DEVICE_UUID_BUFFER_SIZE 80

typedef nvmlReturn_t (*real_nvmlDeviceGetUUID_fn)(nvmlDevice_t, char *, unsigned int);

static real_nvmlDeviceGetUUID_fn get_real_func(void) {
    static real_nvmlDeviceGetUUID_fn cached = NULL;
    static int tried = 0;
    if (!tried) {
        cached = (real_nvmlDeviceGetUUID_fn)dlsym(RTLD_NEXT, "nvmlDeviceGetUUID");
        tried = 1;
    }
    return cached;
}

nvmlReturn_t nvmlDeviceGetUUID(nvmlDevice_t device, char *uuid, unsigned int length) {
    const char *fake = getenv("FAKE_GPU_UUID");
    if (fake && fake[0] != '\0') {
        size_t needed = strlen(fake) + 1;
        if (needed > length) {
            fprintf(stderr, "nvml_uuid_stub: FAKE_GPU_UUID too long (%zu > %u)\n",
                    needed, length);
            return NVML_ERROR_INVALID_ARGUMENT;
        }
        memcpy(uuid, fake, needed);
        return NVML_SUCCESS;
    }

    real_nvmlDeviceGetUUID_fn real = get_real_func();
    if (real) {
        return real(device, uuid, length);
    }

    fputs("nvml_uuid_stub: no FAKE_GPU_UUID and no real nvmlDeviceGetUUID\n", stderr);
    return NVML_ERROR_UNINITIALIZED;
}
