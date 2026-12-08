#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="$ROOT/native/worktree"
UPSTREAM="https://github.com/AmorCool/ReProvision-Reborn_Rootless.git"
REVISION="4c000a3ea7daba52abe464321bbfa39f0f6675d6"
if [ -e "$SOURCE" ]; then echo "Build directory already exists: $SOURCE" >&2; exit 1; fi
git clone "$UPSTREAM" "$SOURCE"
git -C "$SOURCE" checkout --detach "$REVISION"
git -C "$SOURCE" apply --check "$ROOT/native/reinstaller-pro.patch"
git -C "$SOURCE" apply "$ROOT/native/reinstaller-pro.patch"
# Generate the standard icon slots from the selected full-resolution image.
python3 - "$SOURCE" "$ROOT/native/icon.png" <<'PY'
import json,pathlib,subprocess,sys
directory=pathlib.Path(sys.argv[1])/'iOS/Assets.xcassets/AppIcon.appiconset'
seen=set()
for entry in json.loads((directory/'Contents.json').read_text())['images']:
    name=entry.get('filename')
    if not name or name in seen: continue
    seen.add(name)
    pixels=round(float(entry['size'].split('x')[0])*float(entry['scale'][:-1]))
    subprocess.run(['sips','-z',str(pixels),str(pixels),sys.argv[2],'--out',str(directory/name)],check=True,stdout=subprocess.DEVNULL)
PY
cd "$SOURCE"
pod install --repo-update
set -o pipefail
xcodebuild -workspace ReProvision.xcworkspace -scheme iOS -configuration Release -sdk iphoneos -derivedDataPath build CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO AD_HOC_CODE_SIGNING_ALLOWED=YES ARCHS=arm64 ONLY_ACTIVE_ARCH=NO ENABLE_BITCODE=NO ENABLE_ON_DEMAND_RESOURCES=NO IPHONEOS_DEPLOYMENT_TARGET=15.0 build 2>&1 | tee "$ROOT/native/build.log"
mkdir -p "$ROOT/packages" "$ROOT/source-archives"
FOUND=0
for deb in iOS/CydiaPackages/io.evolution.reinstallerpro_*_iphoneos-arm64.deb; do
 [ -f "$deb" ] || continue
 test "$(dpkg-deb -f "$deb" Package)" = io.evolution.reinstallerpro
 test "$(dpkg-deb -f "$deb" Architecture)" = iphoneos-arm64
 cp "$deb" "$ROOT/packages/"
 FOUND=1
done
if [ "$FOUND" != 1 ]; then echo "No valid ReInstaller Pro DEB was built" >&2; exit 1; fi
tar --exclude=.git --exclude=build --exclude=Pods --exclude=iOS/CydiaPackages --exclude=iOS/Package/var/jb/Applications --exclude=iOS/Package/var/jb/usr/libexec -czf "$ROOT/source-archives/ReInstaller-Pro-0.1.0-source.tar.gz" .
