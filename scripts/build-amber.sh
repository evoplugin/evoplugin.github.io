#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${THEOS:?THEOS must point to the installed Theos toolchain}"
git clone https://github.com/PoomSmart/PSHeader.git "$THEOS/include/PSHeader"
git -C "$THEOS/include/PSHeader" checkout --detach e550353cee1bda80884e38b31204133a7048118d
mkdir -p "$ROOT/packages"
for entry in 'icon.png:29' 'icon@2x.png:58' 'icon@3x.png:87'; do
  name="${entry%:*}"; size="${entry#*:}"
  sips -z "$size" "$size" "$ROOT/amber/settings-icon.png" --out "$ROOT/amber/AmberPrefs/Resources/$name" >/dev/null
done
chmod 0755 "$ROOT/amber/layout/DEBIAN/postinst"
for scheme in rootless rootful; do
  if [ "$scheme" = rootless ]; then
    make -C "$ROOT/amber" clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
  else
    # The arm64 build covers older rootful devices. Old arm64e ABI support needs
    # its own Xcode 11 toolchain and is deliberately not claimed by this build.
    make -C "$ROOT/amber" clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME= ARCHS=arm64
  fi
done
for deb in "$ROOT"/amber/packages/io.evolution.amber_*.deb; do
  [ -f "$deb" ] || continue
  stage="$(mktemp -d)"
  dpkg-deb -R "$deb" "$stage"
  if [ "$(dpkg-deb -f "$deb" Architecture)" = iphoneos-arm64 ]; then
    python3 - "$stage/DEBIAN/control" <<'PY'
import pathlib,sys
control=pathlib.Path(sys.argv[1])
control.write_text(control.read_text().replace('firmware (>= 12.0)','firmware (>= 15.0)'))
PY
  fi
  install -m 0644 "$ROOT/amber/LICENSE" "$stage/DEBIAN/copyright"
  dpkg-deb --root-owner-group -Zgzip -b "$stage" "$ROOT/packages/$(basename "$deb")"
  rm -r -- "$stage"
done
find "$ROOT/packages" -name 'io.evolution.amber_*.deb' -exec dpkg-deb -f {} Package Version Architecture \;
