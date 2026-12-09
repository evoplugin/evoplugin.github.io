#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${THEOS:?Theos required}"
module="$ROOT/tgupdatebypass"
mkdir -p "$ROOT/packages" "$ROOT/dist/tgupdatebypass" "$module/TGUpdateBypassPrefs/Resources"
cp "$module/LICENSE" "$module/TGUpdateBypassPrefs/Resources/LICENSE.txt"
chmod 0755 "$module/layout/DEBIAN/preinst"
for entry in 'icon.png:29' 'icon@2x.png:58' 'icon@3x.png:87'; do
 name="${entry%:*}"; size="${entry#*:}"
 sips -z "$size" "$size" "$module/icon.png" --out "$module/TGUpdateBypassPrefs/Resources/$name" >/dev/null
done
cc -std=c11 -Wall -Wextra -Werror -fsanitize=address,undefined "$module/tests/update-policy.c" -o "$RUNNER_TEMP/tg-update-policy"
"$RUNNER_TEMP/tg-update-policy"
clang -fobjc-arc -Wall -Wextra -Werror -framework Foundation "$module/tests/parser-policy.m" -o "$RUNNER_TEMP/tg-parser-policy"
"$RUNNER_TEMP/tg-parser-policy"
clang -fobjc-arc -Wall -Wextra -Werror -Wno-unused-parameter -framework Foundation -framework CoreGraphics "$ROOT/shared/tests/runtime-guard.m" -o "$RUNNER_TEMP/tg-runtime-guard"
"$RUNNER_TEMP/tg-runtime-guard"
for scheme in rootless rootful; do
 if [ "$scheme" = rootless ]; then make -C "$module" clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless;
 else make -C "$module" clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME= ARCHS=arm64; fi
done
for deb in "$module"/packages/io.evolution.tgupdatebypass_*.deb; do
 stage="$(mktemp -d)"; dpkg-deb -R "$deb" "$stage"
 architecture="$(dpkg-deb -f "$deb" Architecture)"
 if [ "$architecture" = iphoneos-arm64 ]; then
  python3 - "$stage/DEBIAN/control" <<'PY'
import pathlib,sys
p=pathlib.Path(sys.argv[1]);p.write_text(p.read_text().replace('firmware (>= 9.0)','firmware (>= 15.0)'))
PY
 fi
 install -m 0644 "$module/LICENSE" "$stage/DEBIAN/copyright"
 python3 - "$stage" "$architecture" <<'PY'
import pathlib,plistlib,re,subprocess,sys
stage=pathlib.Path(sys.argv[1]);rootless=sys.argv[2]=='iphoneos-arm64'
prefix=stage/'var/jb' if rootless else stage
bundle=prefix/'Library/PreferenceBundles/TGUpdateBypassPrefs.bundle'
info=plistlib.loads((bundle/'Info.plist').read_bytes())
assert info['NSPrincipalClass']=='TGUpdateBypassPrefsController'
assert info['CFBundleExecutable']=='TGUpdateBypassPrefs'
prefs=plistlib.loads((bundle/'Root.plist').read_bytes())
assert next(item for item in prefs['items'] if item.get('key')=='Enabled')['default'] is False
assert next(item for item in prefs['items'] if item.get('key')=='LowPowerHints')['default'] is False
directory=prefix/'Library/MobileSubstrate/DynamicLibraries'
dylibs=list(directory.glob('*.dylib'))
assert [p.name for p in dylibs]==['TGUpdateBypass.dylib']
scope=plistlib.loads((directory/'TGUpdateBypass.plist').read_bytes())
assert scope=={'Filter':{'Bundles':['ph.telegra.Telegraph']}},scope
entry=plistlib.loads((prefix/'Library/PreferenceLoader/Preferences/TGUpdateBypass.plist').read_bytes())
assert entry['entry']['isController'] is True
assert (stage/'DEBIAN/preinst').stat().st_mode&0o111
for binary in [dylibs[0],bundle/'TGUpdateBypassPrefs']:
    commands=subprocess.check_output(['otool','-l',str(binary)],text=True)
    versions=[]
    for block in re.split(r'\nLoad command \d+\n',commands):
        if 'cmd LC_BUILD_VERSION' in block:
            versions+=re.findall(r'\bminos (\d+\.\d+(?:\.\d+)?)',block)
        elif 'cmd LC_VERSION_MIN_IPHONEOS' in block:
            versions+=re.findall(r'\bversion (\d+\.\d+(?:\.\d+)?)',block)
    minimums=[tuple(map(int,v.split('.'))) for v in versions]
    expected=(15,0) if rootless else (9,0)
    assert minimums and all(v[:2]==expected for v in minimums),(binary,versions)
print('TGUpdateBypass: Telegram-only filter, defaults, Settings entry, architecture guard and real Mach-O deployment targets verified.')
PY
 dpkg-deb --root-owner-group -Zgzip -b "$stage" "$ROOT/packages/$(basename "$deb")"
 cp "$ROOT/packages/$(basename "$deb")" "$ROOT/dist/tgupdatebypass/$(basename "$deb")"
 rm -r -- "$stage"
done
