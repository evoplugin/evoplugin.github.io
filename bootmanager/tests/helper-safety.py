import os, pathlib, subprocess, tempfile

root = pathlib.Path(__file__).resolve().parents[1]
uid = os.getuid()
with tempfile.TemporaryDirectory(prefix='bootmanager-check-') as temporary:
    fixture = pathlib.Path(temporary)
    helper = fixture / 'helper'
    writer = fixture / 'writer'
    common = ['-fobjc-arc', '-Wno-deprecated-declarations', '-framework', 'Foundation', '-framework', 'ImageIO', '-framework', 'CoreGraphics']
    subprocess.run(['clang', *common, '-DBM_HELPER_TEST=1', f'-DBM_MOBILE_UID={uid}', str(root/'Helper/main.m'), '-o', str(helper)], check=True)
    subprocess.run(['clang', *common, str(root/'tests/fixture.m'), '-o', str(writer)], check=True)
    validator = fixture/'validator'
    validator.write_bytes(helper.read_bytes()); validator.chmod(0o755)
    subprocess.run(['sudo','chown','0:0',str(validator)],check=True)
    base = fixture/'basebin'; base.mkdir(mode=0o755)
    data = fixture/'data'; data.mkdir(mode=0o700)
    pending = data/'pending.jp2'
    subprocess.run([str(writer), str(pending)], check=True)
    valid = pending.read_bytes()
    hook = base/'launchdhook.dylib'; hook.write_bytes(b'fixture: bootlogo.jp2')
    logo = base/'bootlogo.jp2'; logo.write_bytes(b'original image')
    subprocess.run(['sudo','chown','-R','0:0',str(base)], check=True)
    def invoke(action, expected=0):
        result = subprocess.run(['sudo','env',f'BM_TEST_ROOT={fixture}',str(helper),action])
        assert result.returncode == expected, (action,result.returncode,expected)
    def root_write(path, contents):
        subprocess.run(['sudo','tee',str(path)], input=contents, stdout=subprocess.DEVNULL, check=True)
    try:
        invoke('status'); invoke('apply')
        assert logo.read_bytes()==valid
        assert (base/'bootlogo.bootmanager-original.jp2').read_bytes()==b'original image'
        assert logo.stat().st_uid==0 and logo.stat().st_mode & 0o777==0o644
        invoke('apply'); invoke('restore')
        assert logo.read_bytes()==b'original image'
        other = data/'other.jp2'; other.write_bytes(valid)
        pending.unlink(); pending.symlink_to(other); invoke('apply',21)
        assert logo.read_bytes()==b'original image'
        pending.unlink(); os.link(other,pending); invoke('apply',21)
        pending.unlink(); pending.write_bytes(b'not an image'); invoke('apply',21)
        pending.write_bytes(b'x'*(16*1024*1024+1)); invoke('apply',21)
        pending.write_bytes(valid)
        target = fixture/'unchanged'; target.write_bytes(b'keep')
        subprocess.run(['sudo','rm',str(logo)],check=True)
        subprocess.run(['sudo','ln','-s',str(target),str(logo)],check=True)
        invoke('apply',23); assert target.read_bytes()==b'keep'
        subprocess.run(['sudo','rm',str(logo)],check=True)
        invoke('apply'); invoke('restore'); assert not logo.exists()
        invoke('apply'); root_write(logo,b'external change'); invoke('restore',25)
        assert logo.read_bytes()==b'external change'
        invoke('../../etc/passwd',22); invoke('restart',20)
        print('BootManager helper: backup, repeat apply, restore, no original, symlinks, hardlinks, invalid/large images, external changes and fixed commands passed.')
    finally:
        subprocess.run(['sudo','chown','-Rh',f'{uid}:{os.getgid()}',str(base)],check=True)
        subprocess.run(['sudo','chmod','-R','u+rwX',str(base)],check=True)
