#!/bin/bash
set -euo pipefail
SOURCE="$1"
NATIVE="$(cd "$(dirname "$0")" && pwd)"
ZIP="$SOURCE/Shared/libProvision/SSZipArchive"
TESTDIR="$(mktemp -d)"
python3 - "$TESTDIR" <<'PY'
import pathlib,sys,zipfile,stat
p=pathlib.Path(sys.argv[1])
for name,entry in [('valid','Payload/Test.app/Info.plist'),('traversal','../escape'),('absolute',str(p/'absolute-escape'))]:
    with zipfile.ZipFile(p/(name+'.zip'),'w') as z:z.writestr(entry,b'test')
with zipfile.ZipFile(p/'symlink.zip','w') as z:
    item=zipfile.ZipInfo('Payload/Link');item.create_system=3;item.external_attr=(stat.S_IFLNK|0o777)<<16
    z.writestr(item,'../../symlink-escape');z.writestr('Payload/Link/secret',b'test')
PY
xcrun --sdk macosx clang -fobjc-arc -Wno-deprecated-declarations -I"$ZIP" -I"$ZIP/minizip" "$NATIVE/archive-safety-test.m" "$ZIP/SSZipArchive.m" "$ZIP"/minizip/*.c "$ZIP"/minizip/aes/*.c -framework Foundation -framework CoreFoundation -lz -o "$TESTDIR/archive-test"
"$TESTDIR/archive-test" "$TESTDIR"
