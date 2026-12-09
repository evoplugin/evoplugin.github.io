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
python3 - "$SOURCE" "$ROOT/native/release.json" <<'PY'
import json,pathlib,plistlib,re,sys
source=pathlib.Path(sys.argv[1]); version=json.load(open(sys.argv[2]))['version']
assert re.fullmatch(r'\d+\.\d+\.\d+',version)
major,minor,bugfix=version.split('.')
p=source/'iOS/PackageVersion.plist'; value=plistlib.loads(p.read_bytes());value.update(Major=major,Minor=minor,BugFix=bugfix,Stage='',PackageRevision='');p.write_bytes(plistlib.dumps(value))
for name in ('iOS/Package/DEBIAN/control','iOS/Package-rootful/DEBIAN/control'):
    p=source/name;p.write_text(re.sub(r'^Version:.*$',f'Version: {version}',p.read_text(),flags=re.M))
for name in ('Shared/Classes/UI/RPVInstalledViewController.m','iOS/IosHelperInterface.m'):
    p=source/name
    p.write_text(p.read_text().replace('1.1.0',version).replace(' BETA','').replace(chr(92)+'nBETA',''))
for name in ('iOS/Package/DEBIAN/control','iOS/Package-rootful/DEBIAN/control'):
    p=source/name;p.write_text(re.sub(r'^Icon:.*$', 'Icon: https://evoplugin.github.io/assets/ioshelper-v4.png', p.read_text(), flags=re.M))
PY
bash "$ROOT/native/check-archive-safety.sh" "$SOURCE"
# Generate the standard icon slots from the selected full-resolution image.
python3 - "$SOURCE" "$ROOT/native/icon.png" <<'PY'
import json,pathlib,subprocess,sys
assets=pathlib.Path(sys.argv[1])/'iOS/Assets.xcassets'
directory=assets/'IosHelperApple.appiconset'
directory.mkdir(parents=True,exist_ok=True)
catalog=json.loads((assets/'AppIcon.appiconset/Contents.json').read_text())
for entry in catalog['images']:
    if entry.get('filename'): entry['filename']='IHApple-'+entry['filename']
(directory/'Contents.json').write_text(json.dumps(catalog,indent=2))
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
xcodebuild -workspace ReProvision.xcworkspace -scheme iOS -configuration Release -sdk iphoneos -derivedDataPath build CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO AD_HOC_CODE_SIGNING_ALLOWED=YES ARCHS=arm64 ONLY_ACTIVE_ARCH=NO ENABLE_BITCODE=NO ENABLE_ON_DEMAND_RESOURCES=NO IPHONEOS_DEPLOYMENT_TARGET=12.0 OTHER_LDFLAGS='$(inherited) -weak_framework UniformTypeIdentifiers -framework Photos -framework AVKit' build 2>&1 | tee "$ROOT/native/build.log"
mkdir -p "$ROOT/packages" "$ROOT/source-archives"
for layout in rootless rootful; do
 stage="$(mktemp -d)"
 if [ "$layout" = rootless ]; then
  metadata=iOS/Package
  prefix=var/jb/
  arch=iphoneos-arm64
 else
  metadata=iOS/Package-rootful
  prefix=
  arch=iphoneos-arm
 fi
 mkdir -p "$stage/DEBIAN" "$stage/${prefix}Applications" "$stage/${prefix}usr/libexec" "$stage/${prefix}Library/LaunchDaemons"
 cp -R "$metadata/DEBIAN/." "$stage/DEBIAN/"
 cp "$metadata/${prefix}Library/LaunchDaemons/io.evolution.reinstallerpro.daemon.plist" "$stage/${prefix}Library/LaunchDaemons/"
 cp -R iOS/Package/var/jb/Applications/IosHelper.app "$stage/${prefix}Applications/"
 cp iOS/Package/var/jb/usr/libexec/reinstallerprod "$stage/${prefix}usr/libexec/"
 install -m 0644 LICENSE "$stage/DEBIAN/copyright"
 chmod 0755 "$stage/DEBIAN/postinst" "$stage/DEBIAN/prerm"
 version="$(dpkg-deb -f iOS/CydiaPackages/io.evolution.reinstallerpro_*_iphoneos-arm64.deb Version)"
 python3 - "$stage/DEBIAN/control" "$version" <<'PY'
import pathlib,re,sys
p=pathlib.Path(sys.argv[1]);p.write_text(re.sub(r'^Version:.*$', 'Version: '+sys.argv[2], p.read_text(), flags=re.M))
PY
 test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$stage/${prefix}Applications/IosHelper.app/Info.plist")" = IosHelper
 dpkg-deb --root-owner-group -Zgzip -b "$stage" "$ROOT/packages/io.evolution.reinstallerpro_${version}_${arch}.deb"
 rm -r -- "$stage"
done
tar --exclude=.git --exclude=build --exclude=Pods --exclude=iOS/CydiaPackages --exclude=iOS/Package/var/jb/Applications --exclude=iOS/Package/var/jb/usr/libexec -czf "$ROOT/source-archives/IosHelper-${version}-source.tar.gz" .
