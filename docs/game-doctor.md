# Vicegator Game Doctor

Game Doctor is the session-report companion to Performance Lab. It turns the player's observations into a repeatable Markdown report and copies the current telemetry CSV beside it when available.

## Run

From the repository root:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\game-doctor.ps1
```

Answer the prompts after a play session. Leave a prompt blank to keep its default. Reports are written to `reports/` and named `game-doctor-YYYYMMDD-HHMMSS.md`. If `logs/performance-lab.csv` exists, a timestamped copy is placed next to the report.

## What to include

Record the scene (standing still, driving, combat, entering a new area), FPS while idle and moving, worst observed FPS, stutter severity, visual defects, control/camera issues, graphics settings, and a short free-form description. Add screenshots to the chat separately; the script records an optional screenshot path but does not copy images automatically.

## Analysis workflow

Share the generated Markdown report, the paired telemetry CSV, and relevant screenshots in the ChatGPT conversation. The assistant can then correlate symptoms with the captured metrics, identify likely CPU/GPU/memory/streaming bottlenecks, suggest one controlled change at a time, and compare the next report against the baseline.

Player-entered FPS is treated as an estimate until verified by frame-time telemetry (for example, a compatible PresentMon capture). The script is read-only: it does not inject into the game, modify settings, overclock hardware, or apply automatic tuning.
