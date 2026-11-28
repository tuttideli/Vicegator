# Ryzen 5 5600X + RX 7600 performance profile

This is the target profile for the project owner's PC:

- AMD Ryzen 5 5600X: 6 physical cores / 12 logical processors.
- AMD Radeon RX 7600: 8 GB local VRAM.
- System memory: 16 GB.

These are target specifications, not a measured benchmark result. The inherited
RX 6600 / i7-14700KF figures in `docs/findings.md` and the README remain
historical measurements from a different PC.

## What the launcher changes

The default Series S performance profile uses `-HardwareProfile
r5-5600x-rx7600`. Choose `-HardwareProfile generic` to use the older generic
worker and small-buffer thresholds.

| Setting | RX 7600 / 5600X value | Reason |
|---|---:|---|
| `VICTORY_LAND_THREADS` | 4 | Keep landing parallel while leaving CPU scheduling room for the title and presenter |
| `VICTORY_UNDER_THREADS` | 4 | Bound concurrent CPU workers for shader-written memory merges |
| `VICTORY_VIEW_THREADS` | 4 | Bound descriptor/view workers |
| `VICTORY_WIDE_THREADS` | 4 | Spread snapshots, refreshes and copy-back comparisons over more than the 12-logical-CPU default of 3 |
| `VICTORY_CARD_BUFFERS_MIN_KB` | 64 | Allow small, frequently accessed title buffers to be backed by local GPU memory |
| `VICTORY_CARD_BUFFERS_MB` | 768 | Keep the total card-side buffer budget capped |
| `VICTORY_CARD_SMALL_MB` | 256 | Keep a separate cap for small buffers |
| `VICTORY_CARD_AWAKE` | 1 | Avoid repeated low-clock wake-up between short submissions |
| `VICTORY_TEXTURE_STAGE_MS` | 16 | Keep the texture staging pass from taking a large slice of the CPU frame |

The four-thread worker values are a starting balance for a six-core CPU, not
a claim that four is universally optimal. Pools are independent and are only
busy when their corresponding work is scheduled. A controlled A/B with 3, 4
and 5 workers should decide whether more workers improve the native frame
time or merely create contention.

## Why small GPU buffers are enabled

The renderer can mirror title buffers in local VRAM so shaders do not have to
access every small buffer through the host-memory path. The code notes that
small buffers are numerous and that their loads, stores and atomics cross the
bus when they stay in PC memory. Lowering the minimum eligible size from
4 MiB to 64 KiB lets more of these buffers use the GPU-side copy.

This is deliberately bounded: the total card-side buffer cap remains 768 MiB,
and small buffers remain capped at 256 MiB. It does not reserve the entire
8 GB VRAM and does not disable the renderer's dynamic memory-budget checks.
If the logs show VRAM pressure, compare with `-HardwareProfile generic`.

## Memory caution

The inherited RX 6600 test recorded about 20 GiB of private memory and very
little physical/commit headroom during a long session. The owner's PC has
16 GB of system RAM, so this project must not respond by blindly growing
staging buffers, texture pools or card budgets. The runtime's existing
DXGI/system-memory admission and trim logic stays enabled.

For a long-term 30 FPS goal, 32 GB system RAM would provide more headroom for
loading and streaming, but extra RAM alone will not fix the CPU/GPU translation
cost.

## How to compare

Use the same save, scene, route, resolution and graphics settings. Run one
session with the tuned profile and one with the generic profile. Allow shaders
and streaming to settle before collecting the same 45-second window.

Record separately:

- Native FPS and 1% low, plus P50/P95/P99 frame intervals.
- Generated FPS from FidelityFX, never mixed into native FPS.
- CPU preparation time and GPU wait/busy time from the game's frame log.
- Copy and copy-back milliseconds/MB per frame.
- Peak private memory, available physical/commit headroom and local VRAM
  budget/usage.
- Visual quality, missing textures, flicker and stutter.

A higher GPU utilization percentage is not itself success: the goal is lower
native frametime with stable memory headroom and no new visual or stability
regressions.
