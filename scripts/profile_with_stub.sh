#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== query_uuid: capturing GPU UUID from cudaDeviceGetUuid ==="
nvcc -o "${SCRIPT_DIR}/query_uuid" "${SCRIPT_DIR}/query_uuid.cu"
CAPTURED_UUID="$("${SCRIPT_DIR}/query_uuid")"
echo "UUID=${CAPTURED_UUID}"

echo "=== nvml_uuid_stub: building LD_PRELOAD library ==="
gcc -shared -fPIC -o "${SCRIPT_DIR}/nvml_uuid_stub.so" \
    "${SCRIPT_DIR}/nvml_uuid_stub.c" -ldl

echo "=== nsys profile ==="
export FAKE_GPU_UUID="${CAPTURED_UUID}"
export LD_PRELOAD="${SCRIPT_DIR}/nvml_uuid_stub.so${LD_PRELOAD:+:$LD_PRELOAD}"
exec nsys profile \
    --trace=cuda,nvtx \
    --cuda-memory-usage=true \
    --force-overwrite=true \
    --stats=false \
    --output=report \
    "$@"
