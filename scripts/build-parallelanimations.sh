#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${THEOS:?Theos required}"
module="$ROOT/parallelanimations"
mkdir -p "$ROOT/packages" "$ROOT/dist/parallelanimations"
cp "$module/LICENSE" "$module/ParallelAnimationsPrefs/Resources/LICENSE.txt"
for entry in 'icon.png:29' 'icon@2x.png:58' 'icon@3x.png:87'; do
 name="${entry%:*}";size="${entry#*:}"
 sips -z "$size" "$size" "$module/icon.png" --out "$module/ParallelAnimationsPrefs/Resources/$name" >/dev/null
done
clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter -Wno-deprecated-declarations \
 -framework Foundation -framework QuartzCore -framework CoreGraphics "$module/tests/animation-engine.m" -o "$RUNNER_TEMP/parallel-engine"
"$RUNNER_TEMP/parallel-engine"
clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter -framework Foundation -framework CoreGraphics "$module/tests/transition-policy.m" -o "$RUNNER_TEMP/parallel-transitions"
"$RUNNER_TEMP/parallel-transitions"
clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter -framework Foundation -framework CoreGraphics \
 "$ROOT/shared/tests/runtime-guard.m" -o "$RUNNER_TEMP/parallel-runtime-guard"
"$RUNNER_TEMP/parallel-runtime-guard"
clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation -framework CoreFoundation \
 "$ROOT/shared/tests/startup-guard.m" -o "$RUNNER_TEMP/parallel-startup-guard"
"$RUNNER_TEMP/parallel-startup-guard"
for scheme in rootless rootful; do
 make -C "$module" clean
 if [ "$scheme" = rootless ]; then make -j2 -C "$module" package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless;
 else make -j2 -C "$module" package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME= ARCHS=arm64;fi
done
for deb in "$module"/packages/io.evolution.parallelanimations_*.deb; do
 stage="$(mktemp -d)";dpkg-deb -R "$deb" "$stage"
 python3 - "$stage" <<'PY'
import pathlib,plistlib,subprocess,sys
stage=pathlib.Path(sys.argv[1]);rootless=(stage/'var/jb').exists();prefix=stage/'var/jb' if rootless else stage
control=stage/'DEBIAN/control'
if rootless: control.write_text(control.read_text().replace('firmware (>= 12.0)','firmware (>= 15.0)'))
bundle=prefix/'Library/PreferenceBundles/ParallelAnimationsPrefs.bundle'
info=plistlib.loads((bundle/'Info.plist').read_bytes())
assert info['NSPrincipalClass']=='ParallelAnimationsPrefsController'
assert (bundle/info['CFBundleExecutable']).is_file()
items=plistlib.loads((bundle/'Root.plist').read_bytes())['items']
assert next(x for x in items if x.get('key')=='Enabled')['default'] is False
assert all((bundle/n).is_file() for n in ['icon.png','icon@2x.png','icon@3x.png','LICENSE.txt'])
entry=prefix/'Library/PreferenceLoader/Preferences/ParallelAnimations.plist'
assert plistlib.loads(entry.read_bytes())['entry']['label']=='ParallelAnimations'
directory=prefix/'Library/MobileSubstrate/DynamicLibraries'
assert {p.name for p in directory.glob('*.dylib')}=={'ParallelAnimations.dylib'}
assert plistlib.loads((directory/'ParallelAnimations.plist').read_bytes())=={'Filter':{'Bundles':['com.apple.springboard']}}
binary=directory/'ParallelAnimations.dylib'
assert b'homeButtonType' not in binary.read_bytes()
architectures=subprocess.check_output(['lipo','-archs',str(binary)],text=True).strip().split()
assert set(architectures)==({'arm64','arm64e'} if rootless else {'arm64'}),architectures
print('ParallelAnimations: own Settings metadata, rounded icon sizes, disabled default, SpringBoard-only filter and actual binary architectures verified.')
PY
 install -m 0644 "$module/LICENSE" "$stage/DEBIAN/copyright"
 dpkg-deb --root-owner-group -Zgzip -b "$stage" "$ROOT/packages/$(basename "$deb")"
 cp "$ROOT/packages/$(basename "$deb")" "$ROOT/dist/parallelanimations/$(basename "$deb")"
 rm -r -- "$stage"
done

