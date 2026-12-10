# ParallelAnimations

Original SpringBoard animation profile by Неотеч, inspired by the continuous motion described for OriginOS 7. This is not vivo's engine and does not include its code or assets.

The first beta blends replacement basic animations from the current presentation value when the same animation key and property are still active. Independent animation keys continue concurrently. It softens supported springs and basic easing while preserving durations, begin times, groups, delegates, completion ownership and model-layer values. Beta 2 adds guarded native transition interruption on iOS 17 using SBFluidSwitcherViewController and the context touch-cancellation preference. Locked devices, overlays, cross-display, background, live-resize, multiwindow and unknown contexts are excluded. Native completion blocks, workspace transaction bookkeeping and app lifecycle are preserved; this does not guarantee interruption of every app launch. Exact OriginOS 7 behavior and performance require hardware validation.

Scope is limited to recognized Home Screen, folder, Dock and application snapshot/scene view ancestry. Control Center, the lock screen, status bar and keyboard are excluded. Active gestures and scrolls, paused layer ancestry, additive/cumulative/relative animations, keyframes, repeating/autoreversing animations, delayed group children and unsupported properties remain native. Reduce Motion is respected.

Settings: Enabled, continuity, soft springs, Home Screen/app scope, damping, runtime status, Respring, Telegram and MIT license. Enabled is off by default. After enabling, Respring once. An interrupted startup disables only this tweak as a best-effort recovery measure.

NewOS 0.1.0 Beta 4 or later recognizes the process-local motion owner and yields its timing profile while ParallelAnimations is enabled. Earlier NewOS motion profiles cause this beta to stay inactive until that profile is disabled or NewOS is updated. No other tweak's stored preferences are changed.

Rootful arm64 starts at iOS 12; rootless arm64/arm64e starts at iOS 15. Runtime is restricted to iOS 12–18. The requested 26.0–26.0.1 description range is an unverified project target, not supported by this build. Initial device target: the owner's SE 2 / iOS 17.4.1. No physical-device validation has been performed.

Build: `THEOS=... bash scripts/build-parallelanimations.sh` on macOS. CI tests exercise continuity from rendered values, original animation immutability, concurrent keys, grouped channels, exclusions, unchanged timing/delegates/model values, Reduce Motion gating and source scope classification. They do not substitute for testing SpringBoard on an iPhone.

