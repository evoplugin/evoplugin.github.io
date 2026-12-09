#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
module="$1"
case "$module" in iconcustom) target=IconCustom; id=io.evolution.iconcustom;; gestures) target=GesturesPlus; id=io.evolution.gesturesplus;; *) exit 2;; esac
: "${THEOS:?Theos required}"
mkdir -p "$ROOT/packages" "$ROOT/$module/${target}Prefs/Resources"
mkdir -p "$ROOT/dist/$module"
cp "$ROOT/$module/LICENSE" "$ROOT/$module/${target}Prefs/Resources/LICENSE.txt"
for entry in 'icon.png:29' 'icon@2x.png:58' 'icon@3x.png:87'; do
 name="${entry%:*}"; size="${entry#*:}"
 sips -z "$size" "$size" "$ROOT/$module/icon.png" --out "$ROOT/$module/${target}Prefs/Resources/$name" >/dev/null
done
if [ "$module" = iconcustom ]; then
 cc -std=c11 -Wall -Wextra -Werror "$ROOT/iconcustom/tests/grid.c" -o "$RUNNER_TEMP/iconcustom-grid"
 "$RUNNER_TEMP/iconcustom-grid"
fi
clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter -framework Foundation -framework CoreGraphics \
 "$ROOT/shared/tests/runtime-guard.m" -o "$RUNNER_TEMP/evolution-runtime-guard"
"$RUNNER_TEMP/evolution-runtime-guard"
for scheme in rootless rootful; do
 if [ "$scheme" = rootless ]; then make -C "$ROOT/$module" clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless;
 else make -C "$ROOT/$module" clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME= ARCHS=arm64;fi
done
for deb in "$ROOT/$module/packages/${id}"_*.deb; do
 stage="$(mktemp -d)";dpkg-deb -R "$deb" "$stage"
 if [ "$(dpkg-deb -f "$deb" Architecture)" = iphoneos-arm64 ]; then
  python3 - "$stage/DEBIAN/control" <<'PY'
import pathlib,sys
p=pathlib.Path(sys.argv[1]);p.write_text(p.read_text().replace('firmware (>= 12.0)','firmware (>= 15.0)'))
PY
 fi
 install -m 0644 "$ROOT/$module/LICENSE" "$stage/DEBIAN/copyright"
 dpkg-deb --root-owner-group -Zgzip -b "$stage" "$ROOT/packages/$(basename "$deb")"
 cp "$ROOT/packages/$(basename "$deb")" "$ROOT/dist/$module/$(basename "$deb")"
 rm -r -- "$stage"
done
