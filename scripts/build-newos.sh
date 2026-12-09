#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${THEOS:?Theos required}"
work="$(mktemp -d)"
engine="$work/engine"
git init "$engine"
git -C "$engine" remote add origin https://github.com/winaviation-tweaks/liquidass.git
git -C "$engine" fetch --depth 1 origin 3656bb1d3f09d3e1ed7ea5132ddf04a270934ea8
git -C "$engine" checkout --detach FETCH_HEAD
python3 "$ROOT/newos/prepare-engine.py" "$engine"
python3 "$ROOT/newos/make-sounds.py" "$engine/layout/Library/Application Support/NewOS/Sounds"
for entry in 'icon.png:29' 'icon@2x.png:58' 'icon@3x.png:87'; do
 name="${entry%:*}";size="${entry#*:}"
 sips -z "$size" "$size" "$ROOT/newos/icon.png" --out "$engine/LiquidAssPrefs/Resources/$name" >/dev/null
done
cc -std=c11 -Wall -Wextra -Werror "$ROOT/newos/tests/policy.c" -o "$RUNNER_TEMP/newos-policy"
"$RUNNER_TEMP/newos-policy"
clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter -framework Foundation -framework CoreGraphics "$ROOT/shared/tests/runtime-guard.m" -o "$RUNNER_TEMP/newos-runtime-guard"
"$RUNNER_TEMP/newos-runtime-guard"
for scheme in rootless rootful; do
 make -C "$engine" clean
 if [ "$scheme" = rootless ]; then
  make -j2 -C "$engine" package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless TARGET=iphone:clang:16.5:17.0
 else
  make -j2 -C "$engine" package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME= TARGET=iphone:clang:16.5:17.0 ARCHS=arm64
 fi
done
mkdir -p "$ROOT/packages" "$ROOT/dist/newos" "$ROOT/source-archives"
for deb in "$engine"/packages/io.evolution.newos_*.deb; do
 stage="$(mktemp -d)";dpkg-deb -R "$deb" "$stage"
 python3 - "$stage" "$ROOT/newos" <<'PY'
import pathlib,plistlib,shutil,sys
stage=pathlib.Path(sys.argv[1]);source=pathlib.Path(sys.argv[2])
prefix=stage/'var/jb' if (stage/'var/jb').exists() else stage
bundle=prefix/'Library/PreferenceBundles/LiquidAssPrefs.bundle'
info=plistlib.loads((bundle/'Info.plist').read_bytes())
assert info['NSPrincipalClass']=='NewOSPrefsController'
assert (bundle/info['CFBundleExecutable']).is_file()
entry=prefix/'Library/PreferenceLoader/Preferences/LiquidAssPrefs.plist'
assert plistlib.loads(entry.read_bytes())['entry']['label']=='NewOS'
shutil.copytree(source/'LICENSES',bundle/'NewOSLicenses',dirs_exist_ok=True)
shutil.copy2(source/'UPSTREAM.json',bundle/'NewOSLicenses/UPSTREAM.json')
shutil.copy2(source/'LICENSES/LiquidGlass-CC-BY-NC-4.0.txt',stage/'DEBIAN/copyright')
shutil.copy2(source/'NOTICE.txt',stage/'DEBIAN/NewOS-NOTICE.txt')
dylibs={p.name for p in (prefix/'Library/MobileSubstrate/DynamicLibraries').glob('*.dylib')}
assert dylibs=={'liquidass.dylib','LiquidAssBackboardd.dylib','LiquidAssRWB.dylib'},dylibs
assert all((prefix/'Library/Application Support/NewOS/Sounds'/name).is_file() for name in ['lock.wav','unlock.wav'])
assert 'Attribution' in (bundle/'NewOSLicenses/LiquidGlass-CC-BY-NC-4.0.txt').read_text()
print('NewOS: expected engine modules, own Settings entry, original licenses and original UI tones verified.')
PY
 dpkg-deb --root-owner-group -Zgzip -b "$stage" "$ROOT/packages/$(basename "$deb")"
 cp "$ROOT/packages/$(basename "$deb")" "$ROOT/dist/newos/$(basename "$deb")"
 rm -r -- "$stage"
done
version="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["version"])' "$ROOT/newos/release.json")"
tar --exclude=.git --exclude=.theos --exclude=packages -czf "$ROOT/source-archives/NewOS-${version}-source.tar.gz" -C "$engine" .
cp "$ROOT/source-archives/NewOS-${version}-source.tar.gz" "$ROOT/dist/newos/"
