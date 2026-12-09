#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${THEOS:?Theos toolchain required}"
clang -fobjc-arc -Wall -Wextra -Werror -Wno-deprecated-declarations -framework Foundation "$ROOT/bootmanager/tests/project.m" -o "$RUNNER_TEMP/bootmanager-project"
"$RUNNER_TEMP/bootmanager-project"
mkdir -p "$ROOT/packages" "$ROOT/bootmanager/BootManagerPrefs/Resources" "$ROOT/bootmanager/BootManagerApp/Resources"
for entry in 'Icon-60@2x.png:120' 'Icon-60@3x.png:180' 'Icon-76.png:76' 'Icon-76@2x.png:152' 'Icon-83.5@2x.png:167'; do
  name="${entry%:*}"; size="${entry#*:}"
  sips -z "$size" "$size" "$ROOT/bootmanager/icon.png" --out "$ROOT/bootmanager/BootManagerApp/Resources/$name" >/dev/null
done
cat > "$RUNNER_TEMP/bootmanager-icons.swift" <<'SWIFT'
import AppKit
let input = NSImage(contentsOfFile: CommandLine.arguments[1])!
for size in [29,58,87] {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:size,pixelsHigh:size,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
    let rect=NSRect(x:0,y:0,width:CGFloat(size),height:CGFloat(size))
    NSBezierPath(roundedRect:rect,xRadius:CGFloat(size)*0.225,yRadius:CGFloat(size)*0.225).addClip()
    input.draw(in:rect)
    NSGraphicsContext.restoreGraphicsState()
    let name=size==29 ? "icon.png" : (size==58 ? "icon@2x.png" : "icon@3x.png")
    try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[2]).appendingPathComponent(name))
}
SWIFT
swift "$RUNNER_TEMP/bootmanager-icons.swift" "$ROOT/bootmanager/icon.png" "$ROOT/bootmanager/BootManagerPrefs/Resources"
chmod 0755 "$ROOT/bootmanager/layout/DEBIAN/postinst" "$ROOT/bootmanager/layout/DEBIAN/prerm"
for scheme in rootless rootful; do
  if [ "$scheme" = rootless ]; then
    /usr/libexec/PlistBuddy -c 'Set :MinimumOSVersion 15.0' "$ROOT/bootmanager/BootManagerApp/Info.plist"
    make -C "$ROOT/bootmanager" clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
  else
    /usr/libexec/PlistBuddy -c 'Set :MinimumOSVersion 12.0' "$ROOT/bootmanager/BootManagerApp/Info.plist"
    make -C "$ROOT/bootmanager" clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME= ARCHS=arm64
  fi
done
for deb in "$ROOT"/bootmanager/packages/io.evolution.bootmanager_*.deb; do
  stage="$(mktemp -d)"; dpkg-deb -R "$deb" "$stage"
  prefix=""
  if [ "$(dpkg-deb -f "$deb" Architecture)" = iphoneos-arm64 ]; then
    prefix="var/jb/"
    python3 - "$stage/DEBIAN/control" <<'PY'
import pathlib,sys
p=pathlib.Path(sys.argv[1]);p.write_text(p.read_text().replace('firmware (>= 12.0)','firmware (>= 15.0)'))
PY
  fi
  install -m 0644 "$ROOT/bootmanager/LICENSE" "$stage/DEBIAN/copyright"
  python3 - "$stage/${prefix}Applications/BootManager.app" <<'PY'
import pathlib,plistlib,struct,sys
app=pathlib.Path(sys.argv[1])
info=plistlib.loads((app/'Info.plist').read_bytes())
assert info['CFBundleIdentifier']=='io.evolution.bootmanager.app'
assert info['CFBundleExecutable']=='BootManager'
assert info['CFBundleDisplayName']=='BootManager'
assert info['CFBundlePackageType']=='APPL'
assert info['CFBundleVersion']=='11003'
assert info['CFBundleSupportedPlatforms']==['iPhoneOS'] and info['LSRequiresIPhoneOS'] is True
assert info['MinimumOSVersion']==('15.0' if '/var/jb/' in str(app) else '12.0')
assert (app/info['CFBundleExecutable']).is_file()
for name,size in [('Icon-60@2x.png',120),('Icon-60@3x.png',180),('Icon-76.png',76),('Icon-76@2x.png',152),('Icon-83.5@2x.png',167)]:
    data=(app/name).read_bytes()
    assert data[:8]==b'\x89PNG\r\n\x1a\n'
    assert struct.unpack('>II',data[16:24])==(size,size)
print('BootManager app bundle: metadata, executable and all icon sizes verified.')
PY
  install -m 0755 "$stage/${prefix}usr/libexec/bootmanager-helper" "$stage/${prefix}usr/libexec/bootmanager-validate"
  test ! -e "$stage/${prefix}Library/MobileSubstrate/DynamicLibraries/BootManager.dylib"
  for binary in "$stage/${prefix}Applications/BootManager.app/BootManager" "$stage/${prefix}usr/libexec/bootmanager-helper"; do
    test -s "$binary"; ldid -e "$binary" >/dev/null
  done
  python3 - "$stage/${prefix}usr/libexec/bootmanager-helper" <<'PY'
import pathlib,sys
assert b'BM_TEST_ROOT' not in pathlib.Path(sys.argv[1]).read_bytes(), 'Test-only path overrides leaked into production'
PY
  dpkg-deb --root-owner-group -Zgzip -b "$stage" "$ROOT/packages/$(basename "$deb")"
  rm -r -- "$stage"
done
