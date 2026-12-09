#!/usr/bin/env python3
"""Normalize distribution versions while proving executable payloads unchanged."""
import hashlib,io,json,pathlib,plistlib,re,subprocess,tarfile,tempfile,copy
root=pathlib.Path(__file__).resolve().parent.parent
release=json.loads((root/'metadata/current-release.json').read_text())
version=release['version']
assert re.fullmatch(r'\d+\.\d+\.\d+',version)
allowed={'io.evolution.reinstallerpro','io.evolution.amber','io.evolution.iconcustom','io.evolution.gesturesplus'}
assert set(release['packages'])==allowed
def payload(package):
    raw=subprocess.check_output(['dpkg-deb','--fsys-tarfile',str(package)])
    result={}
    with tarfile.open(fileobj=io.BytesIO(raw)) as archive:
        for member in archive:
            path=pathlib.PurePosixPath(member.name)
            assert not path.is_absolute() and '..' not in path.parts
            data=archive.extractfile(member).read() if member.isfile() else b''
            result[member.name]=(member.type,member.mode,member.uid,member.gid,member.linkname,hashlib.sha256(data).hexdigest())
    return result
records=[]
for package,previous in release['packages'].items():
    for architecture in ('iphoneos-arm','iphoneos-arm64'):
        source=root/'packages'/f'{package}_{previous}_{architecture}.deb'
        destination=root/'packages'/f'{package}_{version}_{architecture}.deb'
        before=payload(source)
        with tempfile.TemporaryDirectory(prefix='evolution-release-') as temporary:
            stage=pathlib.Path(temporary)
            subprocess.run(['dpkg-deb','--raw-extract',str(source),temporary],check=True,stdout=subprocess.DEVNULL)
            control=stage/'DEBIAN/control'
            content=control.read_text()
            assert re.search(r'^Package: '+re.escape(package)+r'$',content,re.M)
            content=re.sub(r'^Version:.*$',f'Version: {version}',content,flags=re.M)
            content=re.sub(r'^SileoDepiction:.*\n?','',content,flags=re.M)
            content=re.sub(r'^Depiction:.*\n?','',content,flags=re.M).rstrip()
            content+=f'\nDepiction: https://evoplugin.github.io/depictions/{package}.html\nSileoDepiction: https://evoplugin.github.io/depictions/{package}.json\n'
            control.write_text(content)
            subprocess.run(['dpkg-deb','--root-owner-group','-Zgzip','--build',temporary,str(destination)],check=True,stdout=subprocess.DEVNULL)
        assert payload(destination)==before,f'Payload changed: {package}/{architecture}'
        assert subprocess.check_output(['dpkg-deb','-f',str(destination),'Version'],text=True).strip()==version
        records.append({'id':package,'from':previous,'version':version,'architecture':architecture,'sha256':hashlib.sha256(destination.read_bytes()).hexdigest(),'payloadUnchanged':True})
source_archive=root/'source-archives/IosHelper-1.1.0~beta3-source.tar.gz'
if source_archive.exists():
    destination=root/'source-archives'/f'IosHelper-{version}-source.tar.gz'
    with tarfile.open(source_archive,'r:gz') as original,tarfile.open(destination,'w:gz') as updated:
        for member in original:
            clean=pathlib.PurePosixPath(member.name)
            assert not clean.is_absolute() and '..' not in clean.parts
            data=original.extractfile(member).read() if member.isfile() else None
            name=member.name.removeprefix('./')
            if name=='iOS/PackageVersion.plist':
                value=plistlib.loads(data);value.update(Major='1',Minor='1',BugFix='0',Stage='',PackageRevision='');data=plistlib.dumps(value)
            elif name in ('iOS/Package/DEBIAN/control','iOS/Package-rootful/DEBIAN/control'):
                data=re.sub(rb'^Version:.*$',b'Version: '+version.encode(),data,flags=re.M)
            info=copy.copy(member)
            if data is not None:info.size=len(data)
            updated.addfile(info,io.BytesIO(data) if data is not None else None)
(root/'metadata/release-provenance.json').write_text(json.dumps({'version':version,'packages':records},indent=2)+'\n')
print(f'{len(records)} packages normalized to {version}; all file contents, modes and owners preserved.')
