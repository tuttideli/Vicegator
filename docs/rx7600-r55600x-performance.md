# Ryzen 5 5600X + RX 7600 performance profile

This profile targets the project owner's PC:

- AMD Ryzen 5 5600X: 6 physical cores / 12 logical processors.
- AMD Radeon RX 7600: 8 GB local VRAM.
- System memory: 16 GB.

These are target specifications, not a measured benchmark result. The inherited
RX 6600 / i7-14700KF results in the README remain historical measurements from
a different PC.

## Launcher defaults

The Series S performance profile defaults to `-HardwareProfile
r5-5600x-rx7600`. Use `-HardwareProfile generic` to restore the older generic
worker and small-buffer thresholds.

| Setting | RX 7600 / 5600X value | Reason |
|---|---:|---|
| `VICTORY_LAND_THREADS` | 4 | Parallel landing work while leaving CPU scheduling room for the title and presenter |
| `VICTORY_UNDER_THREADS` | 4 | Bound workers for shader-written memory merges |
| `VICTORY_VIEW_THREADS` | 4 | Bound descriptor/view workers |
| `VICTORY_WIDE_THREADS` | 4 | Spread snapshots, refreshes and copy-back comparisons |
| `VICTORY_CARD_BUFFERS_MIN_KB` | 64 | Allow smaller frequently accessed title buffers to use local GPU memory |
| `VICTORY_CARD_BUFFERS_MB` | 768 | Cap the total card-side buffer budget |
| `VICTORY_CARD_SMALL_MB` | 256 | Separate cap for small buffers |
| `VICTORY_CARD_AWAKE` | 1 | Avoid repeated low-clock wake-up between short submissions |
| `VICTORY_TEXTURE_STAGE_MS` | 16 | Prevent texture staging from monopolizing the submitting CPU thread |

Four workers per pool are a starting balance for a six-core CPU, not a
universally optimal value. A controlled A/B with 3, 4 and 5 workers should
decide whether more workers reduce native frame time or create contention.

## Why small GPU buffers are enabled

The renderer can mirror title buffers in local VRAM so shader loads, stores and
atomics do not always cross the host-memory bus. Lowering the minimum eligible
size from 4 MiB to 64 KiB lets more small title buffers use this GPU-side copy.

The change is bounded: total card-side buffers remain capped at 768 MiB and
small buffers at 256 MiB. It does not reserve all 8 GB of VRAM or disable the
runtime's dynamic DXGI/system-memory admission and trim logic. Compare with
`-HardwareProfile generic` if logs show VRAM pressure.

## Memory caution

The inherited RX 6600 test recorded about 20 GiB of private memory and very
little physical/commit headroom during a long session. The target PC has 16 GB
of system RAM, so staging buffers, texture pools and card budgets are not
increased blindly. 32 GB system RAM would provide more headroom for loading
and streaming, but extra RAM alone will not fix the CPU/GPU translation cost.

## A/B validation

Use the same save, scene, route, resolution and graphics settings. Allow
shaders and streaming to settle, then collect the same 45-second window for
the tuned and generic profiles.

Record separately:

- Native FPS and 1% low, plus P50/P95/P99 frame intervals.
- Generated FPS from FidelityFX; never add it to native FPS in the same metric.
- CPU preparation and GPU wait/busy time from the game's frame log.
- Copy and copy-back milliseconds/MB per frame.
- Peak private memory, available physical/commit headroom and local VRAM usage.
- Visual quality, missing textures, flicker and stutter.

Higher GPU utilization by itself is not success. The goal is lower native
frametime with stable memory headroom and no new visual or stability regressions.
