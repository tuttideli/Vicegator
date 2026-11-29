# Vicegator

**An independent Dark VIctory continuation, now targeting Radeon RX 7600 and 16 GB system RAM.**

Vicegator is a compatibility layer that runs an Xbox Series title on Windows
from files the user supplies. This fork focuses on improving performance,
input support and visual quality on the Radeon RX 7600 while keeping the
upstream architecture, history and credits intact.

The RX 7600 / 16 GB target is supplied by the project owner and is **not yet a
verified benchmark machine**. The original RX 6600 results below remain
historical reference data, not Vicegator RX 7600 results.

**This repository contains no game files, code, or assets.** You need your own
copy of the game. This project is not affiliated with or endorsed by the game's
developer or publisher.

## Does it run?

Yes, through the prologue and into the playable map. The default Series S profile
was stable at **20–30 FPS with FidelityFX frame generation** in tested open-world
stretches on the RX 6600 reference machine below. Those stretches rendered about
10–15 native FPS and generated about 10–15 additional FPS.

All performance numbers here are self-reported measurements from one machine.
They are not guarantees for other scenes, drivers, or systems.

## Historical reference machine (inherited Dark VIctory measurements)

| Component | Tested configuration |
|---|---|
| OS | Windows 11 x64 |
| CPU | Intel Core i7-14700KF, 28 logical processors |
| GPU | AMD Radeon RX 6600, 8 GB, RDNA2 |
| RAM | 23.76 GB available to Windows |
| Output | 1920×1080, Full HD |
| Console profile | Xbox Series S |
| Ray tracing | Off by default |

## Historical benchmark and current Vicegator target

The November 28, 2026 open-world playtest was performed on the inherited
RX 6600 reference machine, using the Series S profile at 1920×1080 borderless,
Ultra Low graphics, FSR 4 Quality, frame generation and shader warm-up.
Streaming and scene complexity still affect frame rate.

A controlled A/B with the same save and settings confirmed
`VICTORY_INPLACE=2` as the default: in-place title buffers produced **2–3 more
displayed FPS** than `VICTORY_INPLACE=0` with frame generation, with **no visual
artifacts**. Set `VICTORY_INPLACE=0` only when diagnosing the host-copy path.
The log separates native and generated rates in
`victory_gpu::framegen ... real_fps=... generated_fps=...` lines.

Frame generation requires the signed AMD FidelityFX SDK 2.4 directory: when
calling the low-level `_play-perf-lab.ps1` launcher directly, pass
`VICTORY_FFX_DIR` in `-More`; `scripts\play.ps1 -FidelityFxDir <path>` sets it for
the normal profile. Without it the runtime logs
`ffx: set VICTORY_FFX_DIR to load frame generation` and no generated frames are
produced.

| Metric | Result in tested gameplay stretches |
|---|---:|
| Native frame rate | About 10–15 FPS |
| Generated frame rate | About 10–15 FPS |
| Combined frame rate | **20–30 FPS** |

Historical milestone-15 measurements from the final map segment:

| Metric | Result |
|---|---:|
| Frame rate | **9.5–10.7 FPS**, normally near 10 |
| CPU preparation | About 75 ms per frame |
| Buffer refresh checks | About 8,000–10,000 per frame |
| Worst descriptor synchronization stall | About 163 ms in one observed window |
| GPU-to-CPU readback/change traffic | About 50–53 MiB per frame |
| Private memory | About 19.5 GiB |
| Resident memory | About 15 GiB |
| Lowest Windows commit headroom during loading | About 224 MiB |
| VRAM headroom near the measured limit | About 200 MiB |

Vicegator's target machine is a Radeon RX 7600 with 8 GB VRAM and 16 GB of
system RAM. The first target profile is 1920×1080, Series S, FSR 4 Quality and
frame generation when the signed AMD SDK is installed. The new default
`rx7600-balanced` preset restores selected details compared with Ultra Low,
while leaving ray-traced shadows off and keeping the card-side cache bounded.
The in-game telemetry panel was removed from the present path. Performance
diagnostics should be collected externally so the game receives no extra
overlay draw or texture copy from this tool.

The project target—not a promise or a measured result—is to approach 30
stable displayed FPS without confusing generated frames with native rendering.
Validation must record native FPS, generated FPS, 1% lows, frametime, RAM,
VRAM and visual quality on the same save and scene.

The next validation target is:

- Average native frame rate of at least **20 FPS** on the inherited reference machine.
- 95% of native frames at or below **55 ms**.
- No crash during loading and at least 15 minutes in the map, including streaming.
- Better Windows commit headroom than milestone-15.
- Recorded RAM and VRAM peaks during loading.

## What Vicegator changes

Vicegator keeps the upstream VIctory foundation and adds focused work on:

- Bounded freshness proofs for repeated buffer-refresh checks.
- Tracked 4 KiB descriptor synchronization with a full-scan fallback.
- Async-compatible D3D12 pass timestamps for render, copy, compare, and readback.
- Live render-target/depth dimension logging, separate from swap-chain size.
- Smaller known-size host-copy windows for root constant-buffer views.
- Snapshot and host-window memory diagnostics.
- Experimental upload-pool growth controls adapted from the Cool Fox fork.
- Full HD output/fullscreen support and reproducible run-local save profiles.
- GameInput keyboard and mouse state support alongside the existing XInput pad path.

See [docs/findings.md](docs/findings.md) and the source comments for the detailed
implementation and the meaning of each `VICTORY_...` switch.

## Requirements

- Windows 10/11 x64.
- CPU with AVX2.
- Direct3D 12 GPU with shader model 6.6 and mesh shaders.
- Rust toolchain pinned by `rust-toolchain.toml`.
- MSVC build tools and Windows SDK.
- Your own dump of the title and its archives.
- The inherited RX 6600 test used 23.76 GB RAM available to Windows.
- The RX 7600 target has 16 GB system RAM, so memory headroom must be measured
  carefully; the profile deliberately does not blindly increase GPU cache caps.
- **32 GB system RAM is recommended** for additional headroom during streaming
  and loading.

## Build and run

```powershell
git clone https://github.com/tuttideli/Vicegator.git
cd Vicegator
copy victory.example.toml victory.toml
# Edit victory.toml and set game_dir, cache_dir, and data_dir for your machine.

cargo build --locked --profile diag -p victory --features diagnostics --target-dir target/series-s-coherence
.\scripts\play.ps1 -Exe '<path-to-your-title-executable>' -SettingsFile '<path-to-session-settings.xml>'
```

The Series S launcher now starts from the measured Dark VIctory
baseline: Full HD borderless, shader warm-up, Stage 3 submission, in-place
title buffers (`VICTORY_INPLACE=2`), six landing workers, a 4 MiB minimum
card-buffer threshold, and bounded 768/256 MiB card-buffer caps. The
experimental RX 7600 profile (four workers in several independent pools and a
64 KiB buffer threshold) remains opt-in until a controlled test proves it is
faster on the target PC. The graphics preset defaults to `game-default`;
choose a preset explicitly with `-SettingsFile` when you intend to change the
game's XML settings. Pass `-FidelityFxDir <path-to-signedbin>` to select the
AMD SDK. The baseline keeps the renderer's existing in-place 32-bit graphics-heap
path enabled, matching Dark VIctory. `-NoPortConstants` disables it for an
A/B test. `-WindowKB 256` narrows memory windows from the baseline 4 MiB grid.
Test the smaller grid separately; neither is assumed faster on every scene.
`-Resolution 1280x720` can be paired with FidelityFX upscaling to reduce the
title's render target size. See [the CPU/GPU tuning notes](docs/rx7600-r55600x-performance.md).
Pass `-FidelityFxDir <path-to-signedbin>` to select your SDK installation.
`-Native` selects the original path, `-NoFrameGeneration` keeps
FidelityFX upscaling active, and `-Windowed` opens a window up to 1600×900.
See [the FidelityFX setup](docs/fidelityfx.md).

For Full HD fullscreen (frame generation is disabled by the launcher in this mode):

```powershell
.\scripts\play.ps1 -Exe '<path-to-your-title-executable>' -Fullscreen
```

Use `scripts\play.ps1 -Safe` when diagnosing a new problem. Ray tracing is opt-in
with `-RayTracing`; the RX 7600 baseline keeps it off until an A/B proves that
its visual gain is worth the frame-time cost.

Before the first run, shader and pipeline preparation can be done ahead of time:

```powershell
.\target\series-s-coherence\diag\victory.exe shaders '<path-to-shader-archives>'
.\target\series-s-coherence\diag\victory.exe warm --used
```

Upstream command reference:
[docs/README-fxceless.md](docs/README-fxceless.md).

## Known limitations

- The translation layer remains memory-heavy; 24 GB is enough for the measured
  baseline but leaves limited commit headroom during loading.
- Heavy scenes and streaming can still reduce frame rate well below the target.
- Some outdoor geometry and streamed textures can flicker or appear late.
- Indoor areas can be too dark without the optional ray-tracing path.
- A new driver or build can stutter while pipelines are created.
- Full HD scene-buffer dimensions are logged because output size alone does not
  prove every internal 3D pass is rendering at 1920×1080.
- Keyboard/mouse input is exposed through GameInput, but the title must poll and
  implement the corresponding PC actions; the bridge cannot invent a PC control
  mapping the title does not contain. Relative mouse motion uses Windows Raw Input
  when the host can register its own window without replacing another receiver;
  otherwise it falls back to cursor-position deltas. Vertical/horizontal wheel
  messages are also passed through. Cursor capture/hiding, sensitivity, smoothing
  and key rebinding remain unfinished.

## Credits

Vicegator is a continuation of a tree of other people's work. Upstream history
and authorship remain acknowledged; the original Dark VIctory measurements and
attributions are retained as historical context.

- **[VIctory](https://github.com/Marvisak/VIctory)** by Marvisak and contributors:
  loader, runtime services, Direct3D 12 back end, and shader recompiler.
- **[avatarmanz/VIctory-7900XTX](https://github.com/avatarmanz/VIctory-7900XTX)**:
  the high-performance AMD fork this tree builds on.
- **[fxceless/victory-fork](https://github.com/fxceless/victory-fork)** and its
  contributors.
- **[DexNom/VIctory](https://github.com/DexNom/VIctory)**: ray-tracing fixes,
  cube gradients, and sparse textures.
- **[Belobug/VIctory-Belobug-AMD](https://github.com/Belobug/VIctory-Belobug-AMD)**:
  ambient light, pipeline workers, and work by romainhedouin.
- **[FQY55kai/ZJOU-VICTORY](https://github.com/FQY55kai/ZJOU-VICTORY)**.
- **[myokex/victory-amd](https://github.com/myokex/victory-amd)**: page-view guards
  and title-memory reads, with Spexivus, joroyt, tightfall, and Joshua Odom.
- **Geckomacabre** and **cxy0072019-sketch**: texture read-back.
- **[codec-d/cool_fox](https://github.com/codec-d/cool_fox)**: upload-pool growth
  and memory-admission work adapted for the Dark experiments.
- **[XCL](https://github.com/ivall/xcl)** was studied for platform behavior; no XCL
  code is included here.
- Original Dark VIctory maintenance and RX 6600 reference tuning: **darksidexc**.
- Vicegator RX 7600 target profile and integration work: **tuttideli**.

## License

GPL-3.0-or-later, as VIctory. See [LICENSE](LICENSE). The repository asset policy
is documented in [docs/asset-policy.md](docs/asset-policy.md).
