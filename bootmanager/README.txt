BootManager 1.1.0 Beta 1 — Evolution — Неотеч

Open BootManager on the Home Screen, then tap Editor. Add up to 100 photos, Apple logos, a background photo or RGB color. Tap an object to resize, stretch width/height, rotate, mirror, reorder or delete it. Test is a fullscreen preview; Apply requires confirmation. The editable project is saved locally. Photos are downsampled before use; only the final flattened image reaches SpringBoard and the image helper.
Nothing is uploaded. Imports are downsampled and exported without source metadata.

Modes:
- Dopamine builds with native userspace-reboot image support: generates a screen-sized
  JPEG 2000 file and applies it to /var/jb/basebin/bootlogo.jp2. The initial bootloader
  Apple logo is unchanged. Compatibility is detected from launchdhook's image support.
- Other jailbreaks: a two-second, tap-dismissible startup image in SpringBoard.
  This appears after SpringBoard starts; it does not replace the earlier loading phase.
- Disabling restores Dopamine's saved image only if it still matches our last apply.
  Reapply after a Dopamine update or theme change, which may replace the native image.

The helper only accepts fixed apply/restore/status/restart commands. It decodes the
mobile-owned image in a separately executed, permanently unprivileged decoder, rejects symlinks/hardlinks/oversized
files, limits dimensions and atomically writes only named files in protected basebin.
No kernel, iBoot, firmware, certificate, credential or network changes are made.
Uninstall attempts to restore the original Dopamine image.

Rootful arm64 binary: iOS 12+. Rootless arm64/arm64e: iOS 15+.
The old arm64e ABI on iOS 12–13 is not included. Firmware range is a project target,
not proof of physical-device verification. Runtime verification is pending.

Integration reference (no Dopamine implementation is copied into this package):
https://github.com/opa334/Dopamine/blob/5b1d2c1c3bf54dd8e3641d29c60cd3a0c13cde88/Application/Dopamine/Jailbreak/DOEnvironmentManager.m
