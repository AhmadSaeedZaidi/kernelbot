# Nsight Systems Profiling on gVisor (Modal)

## Conclusion

**Nsight Systems (`--profiler nsys`) cannot produce a valid CUDA GPU timeline on Modal/gVisor.** This is a platform-level limitation. The `.nsys-rep` trace is collected and saved, but post-processing always fails with `Unrecognized GPU UUID` or `TimeConversion` errors.

## Root Cause

nsys resolves GPU UUIDs from **CUPTI device-attribute records embedded in the `.qdstrm` trace file** during collection (`libcupti.so` → `cuptiActivityPushRange` / `cuptiActivityGetNextRecord`). During export-to-`.nsys-rep`, nsys reads these records to build a UUID→device map. If CUPTI cannot enumerate GPU devices on the platform, those records are absent or malformed, and every CUDA event gets `Unrecognized GPU UUID`.

`nsys status --environment` on Modal/gVisor confirms the issue — **zero CUDA/CUPTI section** in the output (no GPU device listing, no CUPTI capability report). On bare metal this section lists all GPUs and CUPTI availability.

On gVisor, `perf_event_open` syscall is unavailable (`nsys status --environment` reports `Fail`), which blocks CPU–GPU timestamp synchronization, causing the alternative `TimeConversion` failure mode.

## Approaches Attempted (all failed)

### 1. LD_PRELOAD NVML UUID Stub
- C shared library intercepting `nvmlDeviceGetUUID` (and `_v2`) via `dlsym` wrapper
- Baked the real GPU UUID (queried via `cuDeviceGetUuid`) into the `.so` at compile time
- Confirmed the stub loads into the nsys process (constructor fires), `dlsym` catches the symbol lookup, and `stub_impl` is called exactly once with the correct UUID
- **Result:** nsys bypassed it — UUID is read from CUPTI trace records, not NVML

### 2. LD_PRELOAD cuDeviceGetUuid Stub
- Extended the stub to also intercept `cuDeviceGetUuid` from `libcuda.so`
- **Result:** nsys doesn't call `cuDeviceGetUuid` during export — same CUPTI-trace path

### 3. LD_PRELOAD nvmlInit + nvmlDeviceGetCount + nvmlDeviceGetHandleByIndex Stubs
- Wrapped every NVML initialization/enumeration call with logging
- **Result:** nsys calls `dlopen("libnvidia-ml.so")` and `dlsym(nvmlDeviceGetUUID)` once, but **never calls `nvmlInit`, `nvmlDeviceGetCount`, or `nvmlDeviceGetHandleByIndex`** during export. The device handle passed to `nvmlDeviceGetUUID` comes from the trace file, not from live NVML enumeration.

### 4. `/etc/ld.so.preload` Global Registration
- Registered the stub `.so` in `/etc/ld.so.preload` so subprocesses that `clearenv()` still load it
- **Result:** no effect — the code path already went through the stub correctly; the issue is elsewhere

### 5. `nsys status --environment` Diagnostic
- Ran `nsys status --environment` during each profiling run
- **Result:** confirmed no CUDA/CUPTI section on gVisor; on bare metal GPUs this section shows CUPTI version and device UUID list

### 6–9. Other Flags and Configs
- `--cuda-event-trace=true` vs `false`: changes the error between `Unrecognized GPU UUID` and `TimeConversion`, but neither produces a valid GPU timeline
- `--trace=cuda,nvtx` (default), `--cuda-memory-usage=true`
- `CuptiUseRawGpuTimestamps=false` in nsys config file
- All produce the same result: trace collects, export fails

## What Works

- **Static kernel analysis** (`cuobjdump --dump-resource-usage`, `cuobjdump -sass`) works on every runner including Modal. Reports registers, shared memory, local memory, constant memory, and full SASS disassembly.
- **`--profiler ncu`** (Nsight Compute) works on Modal and produces valid kernel-level GPU metrics.
- **The `.nsys-rep` trace is saved** and downloadable even when post-processing fails. It may be openable in the Nsight Systems GUI on a non-gVisor machine.

## Recommendation

Use `--profiler=ncu` for profiling on Modal. For nsys GPU timelines, add a non-gVisor runner (e.g. GitHub Actions NVIDIA runner) or run nsys on a bare-metal machine with the same GPU.
