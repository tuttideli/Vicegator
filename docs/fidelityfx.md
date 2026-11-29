# FidelityFX experiment

scripts/play.ps1 defaults to FidelityFX upscaling and frame generation
in the borderless Full HD Series S profile when AMD-signed SDK 2.4 DX12
DLLs are available. Set -FidelityFxDir to the SDK's signedbin folder
or set VICTORY_FFX_DIR before running the launcher.
-Upscaler fsr4 is the default. Select -Upscaler fsr3 for FSR 3 or
-Upscaler auto to let the SDK select the upscaler provider.
-NoFrameGeneration keeps upscaling active. -Native restores the
original path. -Fullscreen uses exclusive presentation with
interpolation disabled. Shader warm-up is enabled by default.

## Hardware compatibility and provider selection

The current frame-generation bridge deliberately enumerates and selects the
built-in 3.x provider for both the frame-generation effect and its
swap-chain provider. It does not select the FSR Frame Generation 4.x provider:
that integration requires view matrices which the title's current upscaler
handoff does not supply. The implementation therefore logs and disables a
provider that is not version 3.x.

This distinction matters on the Radeon RX 7600:

- AMD lists FSR 3 frame generation for Radeon RX 5000-series and newer
  graphics, which includes the RX 7600.
- AMD's FSR Redstone / FSR 4 frame-generation path is for RX 9000-series
  graphics and above. Do not describe FSR 4 frame generation as supported
  on the RX 7600.
- AMD lists ML-based FSR upscaling for RX 6000, RX 7000 and RX 9000
  graphics. Upscaling and frame generation are separate features; the
  selected upscaler provider is logged at context creation.

The SDK 2.4.0 release notes distinguish FSR Upscaling 4.1.2, FSR 3.1.6
upscaling/frame generation, and FSR Frame Generation 4.0.2. Keep the
launcher/provider selection aligned with those separate capabilities.
Official references:
- AMD FSR compatibility: https://www.amd.com/en/products/graphics/technologies/fidelityfx/super-resolution.html
- AMD FSR SDK 2.4.0 release notes: https://github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/blob/main/Kits/FidelityFX/docs/whats-new/index.md

The local _play-fidelityfx.ps1 profile also supports
-FrameGeneration:$false for native frame-rate comparisons.

The upscaler bridge and RGB9E5 conversion come from
[PastiiJay/klbf-lab at 0a8c5777](https://github.com/PastiiJay/klbf-lab/tree/0a8c5777fbbcab6409c142b0bc1ad7081212fac4).
The frame generation proxy and submission-ordered input handling are
adapted from [AwkGrep256's VIctory PR #1917](https://github.com/Marvisak/VIctory/pull/1917).
Separate UI registration follows [PastiiJay's klbf-amd experiment](https://github.com/PastiiJay/klbf-lab-beta/tree/klbf-amd).
The port retains the upstream GPL-3.0-or-later terms. AMD SDK DLLs are
external dependencies distributed under AMD's SDK terms.

For comparisons, keep the save, route, output resolution and game
settings constant. The host frame meter counts application frames.
The FidelityFX log distinguishes application frames from successful
interpolation callback output. CPU time in Present measures API
blocking. It does not measure input-to-display latency. Use an external
display or latency capture for that metric.
