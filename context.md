# Profiler Feature — Current State

## What's Done
- Full pipeline: CLI `--profiler` → API query param → Modal config dict
- `modal_run_config()` → `run_config()` → `run_evaluation()` → `run_single_evaluation()` → `profile_program()` → `profile_program_nsys()`
- cuobjdump static analysis (SASS + resource usage) runs after profiling in `run_single_evaluation()`
- `MODAL_CUDA_INCLUDE_DIRS` cleared to `[]` so simple CUDA compiles work
- Test submission via `vector_mul_v2/H100/profile?profiler=nsys` reaches Modal, compiles, returns cuobjdump data

## Current Blocker
nsys CLI fails with: `option is ambiguous and matches 'capture-range-end', 'command-file', 'cpu-core-events', ...`

Observed command on Modal:
```
nsys profile -t cuda,nvtx,osrt -o /tmp/.../profile --force-overwrite true -- ./eval.out profile /tmp/file
```

The "option is ambiguous" error lists options all starting with `c`. But the command has no `--c*` flag. Suspicions:
1. `--force-overwrite` may not exist in nsys 2024.5.1 — but it's not a `c*` option
2. `-t` or `-o` might not be supported in this version
3. The error might be from something ELSE in the command, not from our flags

## Modal Mount Issue
Code deployed to `discord-bot-runner` app. `add_local_python_source("libkernelbot")` in `modal_runner.py` should pick up local `src/libkernelbot/` (via PYTHONPATH). Changes to `profile_program_nsys()` in `run_eval.py` should be reflected in Modal runs. The command string in the error output confirms that code IS being picked up on redeploy.

## API Server
Running on port 8000 (PID 273216). Created `vector_mul_v2` leaderboard with simple CUDA task.

## Current `profile_program_nsys()` flags
```python
call = [
    "nsys", "profile",
    "-t", "cuda,nvtx,osrt",
    "-o", str(output_dir / "profile"),
    "--force-overwrite", "true",
    "--",
] + call
```

## Known Good nsys Command (from docs)
```bash
nsys profile --trace=cuda,nvtx,osrt --stats=true --cuda-memory-usage=true -o output ./app
```

## Next Steps
1. Test nsys directly on Modal with a known-working minimal command
2. Identify which flag is causing the "ambiguous option" error  
3. Deploy the working flag set
4. Verify nsys trace zip and cuobjdump data both return to CLI
5. Test popcorn-cli with `--profiler nsys` end-to-end
