# Vicegator Performance Lab (first iteration)

The Performance Lab is an **external, read-only monitor** for Windows PowerShell 5.1. It does not inject into the game, hook Direct3D, change game settings, or alter the launcher. The first iteration provides an always-on-top WinForms overlay and a CSV log.

## Start

From the repository root, while the game is running:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\performance-lab.ps1
```

The default target process is `game_scarlett_master.exe` (without the extension in the process name). Override it if your executable has a different name:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\performance-lab.ps1 -ProcessName 'game_scarlett_master'
```

The overlay is always on top. Close its window to stop monitoring. The log is written to `logs/performance-lab.csv`.

## Metrics and limitations

The first iteration samples once per second:

- Game process CPU time (normalized across logical processors).
- Game process working-set memory.
- Total system RAM pressure.
- Per-process 3D engine utilization when Windows exposes the GPU Engine performance counter.
- Dedicated and shared GPU memory counters when Windows exposes them. These adapter-memory counters are system-wide, not guaranteed to be RX 7600-only.

**FPS and frame time:** these are intentionally not guessed from CPU/GPU usage. To populate them, supply a live CSV produced by PresentMon with columns `Application` or `ProcessID` and `MsBetweenPresents` (or `FrameTime`):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\performance-lab.ps1 -PresentMonCsv 'C:\path\to\presentmon.csv'
```

PresentMon versions differ in their command-line and CSV schemas. Start PresentMon separately and verify that its CSV is being updated and contains the target game's process. If the schema does not match, FPS will remain unavailable while the other telemetry continues.

GPU temperature, clock, power, per-adapter VRAM attribution, visual quality scoring, screenshots, and automatic tuning are not part of this first iteration. Windows does not expose all of those consistently through the built-in PowerShell/CIM providers. Use a trusted hardware monitor for temperature/clock validation and share screenshots or captured logs for visual review.

## Interpretation

- High GPU 3D utilization with low CPU pressure can indicate a GPU-bound scene.
- One or more CPU-heavy threads can bottleneck a game even when total CPU usage looks modest; this process-level aggregate alone cannot identify the hot thread.
- High dedicated memory usage can increase residency pressure, but the initial adapter-memory counters are system-wide and must not be treated as exact game VRAM usage.
- FPS averages alone hide stutter. Compare frame-time consistency and 1% lows using a frame-time-capable PresentMon capture before changing settings.

Do not automatically change clocks, voltage, fan curves, registry values, or graphics settings based on a single sample. Establish a repeatable baseline (same save/location and a 60-second capture), then compare one change at a time.
