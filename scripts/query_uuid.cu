#include <cuda_runtime.h>
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char *argv[]) {
    int dev = 0;
    if (argc > 1) {
        dev = atoi(argv[1]);
    }

    int count;
    cudaError_t err = cudaGetDeviceCount(&count);
    if (err != cudaSuccess) {
        fprintf(stderr, "cudaGetDeviceCount: %s\n", cudaGetErrorString(err));
        return 1;
    }
    if (dev >= count) {
        fprintf(stderr, "Device %d not available (count=%d)\n", dev, count);
        return 1;
    }

    cudaUUID_t uuid;
    err = cudaDeviceGetUuid(&uuid, dev);
    if (err != cudaSuccess) {
        fprintf(stderr, "cudaDeviceGetUuid: %s\n", cudaGetErrorString(err));
        return 1;
    }

    printf("GPU-%02X%02X%02X%02X-%02X%02X-%02X%02X-"
           "%02X%02X-%02X%02X%02X%02X%02X%02X\n",
           (unsigned char)uuid.bytes[0],  (unsigned char)uuid.bytes[1],
           (unsigned char)uuid.bytes[2],  (unsigned char)uuid.bytes[3],
           (unsigned char)uuid.bytes[4],  (unsigned char)uuid.bytes[5],
           (unsigned char)uuid.bytes[6],  (unsigned char)uuid.bytes[7],
           (unsigned char)uuid.bytes[8],  (unsigned char)uuid.bytes[9],
           (unsigned char)uuid.bytes[10], (unsigned char)uuid.bytes[11],
           (unsigned char)uuid.bytes[12], (unsigned char)uuid.bytes[13],
           (unsigned char)uuid.bytes[14], (unsigned char)uuid.bytes[15]);
    return 0;
}
