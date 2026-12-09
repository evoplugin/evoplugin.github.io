#!/usr/bin/env python3
"""Adapt a pinned, separately licensed Liquid Glass source checkout for NewOS."""
import json,pathlib,re,shutil,subprocess,sys
here=pathlib.Path(__file__).resolve().parent
engine=pathlib.Path(sys.argv[1]).resolve()
manifest=json.loads((here/'UPSTREAM.json').read_text(encoding='utf-8'))
revision=subprocess.check_output(['git','-C',str(engine),'rev-parse','HEAD'],text=True).strip()
assert revision==manifest['revision'],revision
release=json.loads((here/'release.json').read_text(encoding='utf-8'))
for p in engine.rglob('*'):
    if not p.is_file() or '.git' in p.relative_to(engine).parts: continue
    if p.suffix not in ('.h','.m','.mm','.x','.plist','.strings'): continue
    text=p.read_text(encoding='utf-8-sig')
    text=text.replace('dylv.liquidassprefs','io.evolution.newos')
    text=text.replace('dylv.liquidass/BackboarddSafeMode','io.evolution.newos/RendererRecovery')
    text=text.replace('liquidass-backboardd-','newos-backboardd-')
    p.write_text(text,encoding='utf-8',newline='\n')

# A missing master preference must mean disabled, including the host router.
p=engine/'Shared/LGGlassKit.x';text=p.read_text()
old='if (![prefix isEqualToString:@"Global"] && [global isKindOfClass:[NSNumber class]] && ![global boolValue])'
assert old in text
text=text.replace(old,'if (![global isKindOfClass:[NSNumber class]] || ![global boolValue])')
p.write_text(text,newline='\n')

p=engine/'Shared/LGHostRegistry.h';lines=p.read_text().splitlines();found=False
for n,line in enumerate(lines):
    if line.lstrip().startswith('X(PillHUD,'):
        lines[n] = line.rstrip() + ' ' + chr(92) + '\n' + '    X(Camera, "dylv.liquidglass.camera", "Camera", 0.14f, 18.0f, 100.0f, 1.6f, 1.5f, 1.0f, 1.0f, 0.5f, "#FFFFFF33", "#00000033")'
        found=True;break
assert found,'Camera host insertion point changed'
p.write_text('\n'.join(lines)+'\n',newline='\n')

p=engine/'LiquidAssPrefs/LGPrefsDataSupport.m';text=p.read_text();old='return LGLocalized(@"prefs.app_name");';assert old in text
p.write_text(text.replace(old,'return @"NewOS";'),newline='\n')

# The source engine remains independently attributed; NewOS supplies its own UI.
for name in ['NewOSMain.x','NewOSExtras.x','NewOSPrefsController.m','NewOSPolicy.h']:
    destination=engine/('Tweak.x' if name=='NewOSMain.x' else 'Hooks/NewOSExtras.x' if name=='NewOSExtras.x' else 'LiquidAssPrefs/NewOSPrefsController.m' if name=='NewOSPrefsController.m' else 'Shared/NewOSPolicy.h')
    shutil.copy2(here/'Support'/name,destination)
shutil.copy2(here.parent/'shared/RuntimeGuard.h',engine/'Shared/NewOSRuntimeGuard.h')
shutil.copy2(here.parent/'iconcustom/ImageAppearance.h',engine/'Shared/NewOSImageAppearance.h')

p=engine/'Makefile';text=p.read_text().replace('UIKit QuartzCore CoreText CoreGraphics CoreMotion','UIKit QuartzCore CoreText CoreGraphics CoreMotion CoreImage AudioToolbox')
p.write_text(text,newline='\n')
p=engine/'LiquidAssPrefs/Makefile';text=p.read_text().replace('UIKit QuartzCore CoreText CoreGraphics CoreMotion','UIKit QuartzCore CoreText CoreGraphics CoreMotion AudioToolbox')
text=text.replace('LiquidAssPrefs_EXTRA_FRAMEWORKS += AltList','')
text=text.replace('LiquidAssPrefs_RESOURCE_FILES = ../changelogs','LiquidAssPrefs_RESOURCE_FILES = ../changelogs\nLiquidAssPrefs_RESOURCE_DIRS = Resources ../NewOSLicenses')
p.write_text(text,newline='\n')

# Keep compatibility API deprecations visible without treating them as ABI errors.
for makefile in engine.rglob('Makefile'):
    text=makefile.read_text()
    text=re.sub(r'^([A-Za-z][A-Za-z0-9_]*_CFLAGS\s*[+:?]?=)(.*)$',r'\1\2 -Wno-error=deprecated-declarations',text,flags=re.M)
    makefile.write_text(text,newline='\n')

import plistlib
p=engine/'LiquidAssPrefs/Resources/Info.plist';value=plistlib.loads(p.read_bytes())
value.update(NSPrincipalClass='NewOSPrefsController',CFBundleIdentifier='io.evolution.newos',CFBundleShortVersionString='0.1.0',CFBundleVersion='0.1.0')
value['NSPhotoLibraryUsageDescription']='NewOS uses photo access only when you choose a custom backdrop.'
p.write_bytes(plistlib.dumps(value))
entry={'entry':{'bundle':'LiquidAssPrefs','cell':'PSLinkCell','detail':'NewOSPrefsController','icon':'icon.png','isController':True,'label':'NewOS'}}
for name in ['LiquidAssPrefs/Resources/entry.plist','LiquidAssPrefs/layout/Library/PreferenceLoader/Preferences/LiquidAssPrefs.plist']:
    (engine/name).write_bytes(plistlib.dumps(entry))
shutil.copytree(here/'LICENSES',engine/'NewOSLicenses',dirs_exist_ok=True)
shutil.copy2(here/'UPSTREAM.json',engine/'NewOSLicenses/UPSTREAM.json')

# AltList is a runtime dependency, loaded only when its app picker is opened.
# Do not embed or statically link a separate prebuilt third-party framework.
p=engine/'LiquidAssPrefs/LGPrefsUIHelpers.m';text=p.read_text()
old='#import <AltList/ATLApplicationListMultiSelectionController.h>';assert old in text
text=text.replace(old,'#import <Preferences/PSListController.h>')
old='ATLApplicationListMultiSelectionController *list =\n        [ATLApplicationListMultiSelectionController new];';assert old in text
text=text.replace(old,'''Class pickerClass = NSClassFromString(@"ATLApplicationListMultiSelectionController");
    if (!pickerClass) {
        for (NSString *path in @[@"/var/jb/Library/Frameworks/AltList.framework", @"/Library/Frameworks/AltList.framework"])
            [[NSBundle bundleWithPath:path] load];
        pickerClass = NSClassFromString(@"ATLApplicationListMultiSelectionController");
    }
    if (!pickerClass) { LGPresentInfoSheet(controller, title, @"AltList could not be loaded."); return; }
    PSListController *list = [[pickerClass alloc] init];''')
p.write_text(text,newline='\n')

# Cap optional motion-highlight refreshes in the NewOS Lite profile.
p=engine/'Shared/LGLiveBackdropView.m';text='#import \"LGSharedSupport.h\"\n'+p.read_text()
anchor='[sLGMotionDisplayLink addToRunLoop:NSRunLoop.mainRunLoop'
assert anchor in text
text=text.replace(anchor,'sLGMotionDisplayLink.preferredFramesPerSecond = LG_prefBool(@"NewOS.LiteMode", YES) ? 30 : 60;\n        '+anchor)
p.write_text(text,newline='\n')

(engine/'control').write_text(f'''Package: io.evolution.newos
Name: NewOS
Version: {release['version']}
Architecture: iphoneos-arm
Description: iOS 17 - Customize glass surfaces, icons, animations and system appearance in one place.
Author: Неотеч
Maintainer: Неотеч
Section: Tweaks
Depends: mobilesubstrate, preferenceloader, com.opa334.altlist, firmware (>= 17.0), firmware (<< 18.0)
Provides: dylv.liquidass (= 0.1.1-2b)
Conflicts: dylv.liquidass, dylv.blurless
Replaces: dylv.liquidass, dylv.blurless
Homepage: https://evoplugin.github.io/
Depiction: https://evoplugin.github.io/depictions/io.evolution.newos.html
Icon: https://evoplugin.github.io/assets/newos.png
''',encoding='utf-8',newline='\n')
print('NewOS: pinned engine adapted; default-off router, independent preferences, original licenses and own modules installed.')

