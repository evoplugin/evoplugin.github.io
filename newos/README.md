# NewOS

First integration build for jailbroken iOS 17, initially targeting the owner's iPhone SE 2 on iOS 17.4.1. Master Enabled is off by default. Apply the NewOS preset in Settings and Respring after installation. The renderer replaces the separately installed Liquid (Gl)ass package through normal package conflicts/provides; it is not intended to run alongside a second copy of that engine.

The bundle combines the pinned, CC BY-NC 4.0 Liquid (Gl)ass engine with original NewOS settings and extensions. It remains free and noncommercial. Original attribution is retained in LICENSES, Settings and the source archive. 26Home and 26Cam source/redistribution permissions were not available, and their binaries are not copied into this package. 26Anim was studied as a reference; NewOS animation timing uses an original public Core Animation implementation.

Implemented in this integration source, pending device validation:

- Glass engine controls: lock-screen clock, Dock, folders, Control Center, notifications, navigation/controls and supported app surfaces. Advanced per-surface and app-exclusion controls come from the source engine.
- Icon image modes: original, dark, translucent and tinted; native image getters are guarded and output is cached. This does not include a complete new Apple icon asset pack. Original mode preserves an existing theme such as 26Home; interactions with other theme engines remain unverified.
- Animation profile: copied SpringBoard Core Animations with bounded timing and mild spring damping, respecting Reduce Motion and preserving paused, repeating and long animations.
- Camera styling: glass top/bottom bars and the native mode dial. It preserves native camera controls and does not implement the complete iOS 26 layout.
- Optional original soft lock/unlock tones. No Apple audio pack, camera shutter suppression or notification-sound remapping.
- Cosmetic About-page version label 26.7.3. The actual system version, compatibility checks, system files and updates are not spoofed.
- Lite profile: reduces optional motion-highlight refresh rate; performance/battery improvements have not been benchmarked.
- Original renderer recovery and an additional NewOS startup-pending guard. Recovery is best effort, not a guarantee against every crash.

The goal is a cohesive iOS 26-inspired interface, not a claim that every iOS 26 feature has been ported. This build is not yet validated on hardware. Support for iOS 12.0-18.7.1 is future work; package firmware constraints deliberately limit this build to iOS 17.
