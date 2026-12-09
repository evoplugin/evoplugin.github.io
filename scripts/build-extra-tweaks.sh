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
 clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter -framework Foundation -framework CoreGraphics "$ROOT/iconcustom/tests/grid-info.m" -o "$RUNNER_TEMP/iconcustom-grid-info"
 "$RUNNER_TEMP/iconcustom-grid-info"
 clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter -framework Foundation -framework CoreGraphics -framework CoreImage "$ROOT/iconcustom/tests/image-appearance.m" -o "$RUNNER_TEMP/iconcustom-images"
 "$RUNNER_TEMP/iconcustom-images"
 clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation "$ROOT/iconcustom/tests/menu-policy.m" -o "$RUNNER_TEMP/iconcustom-menu"
 "$RUNNER_TEMP/iconcustom-menu"
fi
if [ "$module" = gestures ]; then
 cc -std=c11 -Wall -Wextra -Werror "$ROOT/gestures/tests/gesture-policy.c" -o "$RUNNER_TEMP/gestures-policy"
 "$RUNNER_TEMP/gestures-policy"
 cc -std=c11 -Wall -Wextra -Werror "$ROOT/gestures/tests/reveal-policy.c" -o "$RUNNER_TEMP/gestures-reveal"
 "$RUNNER_TEMP/gestures-reveal"
 clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter -framework Foundation -framework CoreGraphics "$ROOT/gestures/tests/system-input.m" -o "$RUNNER_TEMP/gestures-input"
 "$RUNNER_TEMP/gestures-input"
 clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter -framework Foundation -framework CoreGraphics "$ROOT/gestures/tests/action-router.m" -o "$RUNNER_TEMP/gestures-router"
 "$RUNNER_TEMP/gestures-router"
fi
clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter -framework Foundation -framework CoreGraphics \
 "$ROOT/shared/tests/runtime-guard.m" -o "$RUNNER_TEMP/evolution-runtime-guard"
"$RUNNER_TEMP/evolution-runtime-guard"
clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation -framework CoreFoundation "$ROOT/shared/tests/startup-guard.m" -o "$RUNNER_TEMP/evolution-startup-guard"
"$RUNNER_TEMP/evolution-startup-guard"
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
 python3 - "$stage" "$target" <<'PY'
import pathlib,plistlib,sys
stage=pathlib.Path(sys.argv[1]);target=sys.argv[2]
prefix=stage/'var/jb' if (stage/'var/jb').exists() else stage
bundle=prefix/'Library/PreferenceBundles'/f'{target}Prefs.bundle'
if target=='IconCustom':
    entry=prefix/'Library/PreferenceLoader/Preferences/IconCustom.plist'
    if entry.exists(): entry.unlink()
    assert not entry.exists(), 'IconCustom is controlled from Home Screen Customize only'
info=plistlib.loads((bundle/'Info.plist').read_bytes())
assert info['NSPrincipalClass']==f'{target}PrefsController'
assert info['CFBundleExecutable']==f'{target}Prefs'
assert (bundle/info['CFBundleExecutable']).is_file()
prefs=plistlib.loads((bundle/'Root.plist').read_bytes())
assert next(item for item in prefs['items'] if item.get('key')=='Enabled')['default'] is False
dylibs=list((prefix/'Library/MobileSubstrate/DynamicLibraries').glob('*.dylib'))
assert [p.name for p in dylibs]==[f'{target}.dylib'],dylibs
assert b'homeButtonType' not in dylibs[0].read_bytes()
print(f'{target}: preferences metadata, disabled default and SpringBoard-only payload verified.')
PY
 dpkg-deb --root-owner-group -Zgzip -b "$stage" "$ROOT/packages/$(basename "$deb")"
 cp "$ROOT/packages/$(basename "$deb")" "$ROOT/dist/$module/$(basename "$deb")"
 rm -r -- "$stage"
done
