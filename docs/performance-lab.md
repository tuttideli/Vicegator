# Vicegator Performance Lab

The Performance Lab is an external, read-only console sampler for Windows PowerShell 5.1. It does not inject into the game, hook Direct3D, create an overlay/window, change game settings, or alter the launcher. It prints one compact line per sample and appends the same data to CSV.

## Start

From the repository root, while the game is running:

powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\performance-lab.ps1

The default target process is game_scarlett_master.exe (without the extension in the process name). Override it if your executable has a different name:

powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\performance-lab.ps1 -ProcessName 'game_scarlett_master'

Press Ctrl+C to stop. The log is written to logs/performance-lab.csv. There is no floating panel or in-game FPS counter.

## Metrics and limitations

The sampler runs once per second by default:

- Game process CPU time (normalized across logical processors).
- Game process working-set memory.
- System RAM usage, available RAM, and available commit headroom.
- Per-process 3D engine utilization when Windows exposes the GPU Engine performance counter.
- Dedicated and shared GPU memory counters when Windows exposes them. These adapter-memory counters are system-wide, not guaranteed to be RX 7600-only.

FPS and frame time are not guessed from CPU/GPU usage. To populate these columns, supply a live CSV produced by PresentMon with columns Application or ProcessID and MsBetweenPresents (or FrameTime):

powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\performance-lab.ps1 -PresentMonCsv 'C:\path\to\presentmon.csv'

PresentMon versions differ in their command-line and CSV schemas. Start PresentMon separately and verify that its CSV is being updated and contains the target game's process. If the schema does not match, the FPS and frame-time columns remain empty while the other telemetry continues.

GPU temperature, clock, power, per-adapter VRAM attribution, visual quality scoring, screenshots, and automatic tuning are not part of this sampler. Use a trusted hardware monitor for temperature/clock validation and share captured logs or screenshots for visual review.

## Interpretation

- High GPU 3D utilization with low CPU pressure can indicate a GPU-bound scene.
- One or more CPU-heavy threads can bottleneck a game even when total CPU usage looks modest; this process-level aggregate alone cannot identify the hot thread.
- High dedicated memory usage can increase residency pressure, but the initial adapter-memory counters are system-wide and must not be treated as exact game VRAM usage.
- FPS averages alone hide stutter. Compare frame-time consistency and 1% lows using a frame-time-capable PresentMon capture before changing settings.

Do not automatically change clocks, voltage, fan curves, registry values, or graphics settings based on a single sample. Establish a repeatable baseline (same save/location and a 60-second capture), then compare one change at a time.
