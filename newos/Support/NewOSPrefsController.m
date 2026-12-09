#import <UIKit/UIKit.h>
#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <CoreFoundation/CoreFoundation.h>
#include <math.h>
#import "LGPSurfaceController.h"
#import "LGPrefsSurfaceCatalog.h"
#import "LGPrefsDataSupport.h"
#import "../Shared/LGHostRegistry.h"
#import "../Shared/LGSharedSupport.h"

@interface NewOSPrefsController:PSListController<UIColorPickerViewControllerDelegate>
@property(nonatomic)BOOL globalColor;
@end
@implementation NewOSPrefsController
-(id)readPreferenceValue:(PSSpecifier*)s{return LGReadPreferenceObject([s propertyForKey:@"key"],[s propertyForKey:@"default"]);}
-(void)setPreferenceValue:(id)value specifier:(PSSpecifier*)s{
 NSString *key=[s propertyForKey:@"key"];if(!key)return;LGWritePreferenceObject(key,value);
 if([key isEqualToString:@"NewOS.LiteMode"]&&[value boolValue])LGWritePreference(@"Specular.Motion.Enabled",@NO);
}
-(PSSpecifier*)group:(NSString*)title footer:(NSString*)footer{
 PSSpecifier *s=[PSSpecifier preferenceSpecifierNamed:title target:self set:NULL get:NULL detail:nil cell:PSGroupCell edit:nil];if(footer)[s setProperty:footer forKey:@"footerText"];return s;
}
-(PSSpecifier*)toggle:(NSString*)title key:(NSString*)key fallback:(BOOL)fallback{
 PSSpecifier *s=[PSSpecifier preferenceSpecifierNamed:title target:self set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:) detail:nil cell:PSSwitchCell edit:nil];[s setProperty:key forKey:@"key"];[s setProperty:@(fallback)forKey:@"default"];return s;
}
-(PSSpecifier*)action:(NSString*)title selector:(SEL)action{
 PSSpecifier *s=[PSSpecifier preferenceSpecifierNamed:title target:self set:NULL get:NULL detail:nil cell:PSButtonCell edit:nil];[s setButtonAction:action];return s;
}
-(PSSpecifier*)page:(NSString*)title identifier:(NSString*)page{
 PSSpecifier *s=[PSSpecifier preferenceSpecifierNamed:title target:self set:NULL get:NULL detail:NewOSPrefsController.class cell:PSLinkCell edit:nil];[s setProperty:page forKey:@"NewOSPage"];return s;
}
-(NSArray*)specifiers{
 if(_specifiers)return _specifiers;NSMutableArray *items=[NSMutableArray array];NSString *page=[self.specifier propertyForKey:@"NewOSPage"];
 if(!page){
  [items addObject:[self group:@"NewOS · 0.1.0 Beta 2" footer:@"Для iOS 17. После установки и включения нужен Respring. Это оформление системы; реальные версия iOS и функции оборудования сохраняются."]];
  [items addObject:[self toggle:@"Enabled" key:@"Global.Enabled" fallback:NO]];
  if(LGBackboardSafeModeActive())[items addObject:[self action:@"Сбросить защиту renderer" selector:@selector(recoverRenderer)]];
  [items addObject:[self action:@"Применить пресет NewOS" selector:@selector(applyPreset)]];
  [items addObject:[self group:@"Рабочий стол" footer:nil]];
  [items addObject:[self page:@"Иконки и перекраска" identifier:@"icons"]];
  [items addObject:[self page:@"Анимации" identifier:@"motion"]];
  [items addObject:[self action:@"Dock" selector:@selector(openDock)]];
  [items addObject:[self action:@"Папки" selector:@selector(openFolders)]];
  [items addObject:[self group:@"Liquid Glass" footer:@"Поверхности, часы и системные элементы используют адаптированный открытый движок Liquid (Gl)ass."]];
  [items addObject:[self action:@"Экран блокировки и часы" selector:@selector(openLockscreen)]];
  [items addObject:[self action:@"Пункт управления" selector:@selector(openControlCenter)]];
  [items addObject:[self action:@"Уведомления" selector:@selector(openNotifications)]];
  [items addObject:[self action:@"Приложения и системные элементы" selector:@selector(openControls)]];
  [items addObject:[self action:@"Перекрасить стекло везде" selector:@selector(chooseGlobalColor)]];
  [items addObject:[self group:@"Система" footer:nil]];
  [items addObject:[self page:@"Камера" identifier:@"camera"]];[items addObject:[self page:@"Звуки" identifier:@"sounds"]];
  [items addObject:[self page:@"Плавность и расход ресурсов" identifier:@"performance"]];[items addObject:[self page:@"Версия в «Об устройстве»" identifier:@"version"]];
  [items addObject:[self action:@"Применить / Respring" selector:@selector(confirmRespring)]];
  [items addObject:[self group:@"Неотеч" footer:@"@NeooTechh · NewOS — оформление iOS 17. Полная копия iOS 26 и проверка на устройстве ещё не завершены."]];
  [items addObject:[self action:@"Telegram · @NeooTechh" selector:@selector(openTelegram)]];[items addObject:[self action:@"Лицензии" selector:@selector(openLicenses)]];
  [items addObject:[self action:@"Отключить и сбросить NewOS" selector:@selector(confirmReset)]];
 }else if([page isEqualToString:@"icons"]){
  [items addObject:[self group:@"Иконки" footer:@"Оригинал сохраняет установленную тему, включая 26Home. Тёмный, прозрачный и тонированный режимы преобразуют нативные изображения; точные новые рисунки Apple не добавляются."]];
  PSSpecifier *s=[PSSpecifier preferenceSpecifierNamed:@"Оформление" target:self set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:) detail:NSClassFromString(@"PSListItemsController") cell:PSLinkListCell edit:nil];[s setProperty:@"NewOS.IconMode" forKey:@"key"];[s setProperty:@0 forKey:@"default"];[s setProperty:@[@0,@1,@2,@3]forKey:@"validValues"];s.titleDictionary=@{@0:@"Оригинал",@1:@"Тёмные",@2:@"Прозрачные",@3:@"С оттенком"};[items addObject:s];
  [items addObject:[self action:@"Цвет значков" selector:@selector(chooseIconColor)]];[items addObject:[self toggle:@"Стекло под значками" key:@"AppIcons.Enabled" fallback:NO]];
  [items addObject:[self action:@"Параметры стекла значков" selector:@selector(openIconGlass)]];
 }else if([page isEqualToString:@"motion"]){
  [items addObject:[self group:@"Анимации" footer:@"Ускорение и мягкая настройка пружин SpringBoard. Остановленные и бесконечные анимации сохраняются; «Уменьшение движения» учитывается. Взаимодействие со свайпами ещё требует проверки."]];
  [items addObject:[self toggle:@"Профиль анимаций NewOS" key:@"NewOS.MotionEnabled" fallback:NO]];
  PSSpecifier *s=[PSSpecifier preferenceSpecifierNamed:@"Длительность" target:self set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:) detail:nil cell:PSSliderCell edit:nil];[s setProperty:@"NewOS.AnimationScale"forKey:@"key"];[s setProperty:@.85 forKey:@"default"];[s setProperty:@.65 forKey:@"min"];[s setProperty:@1.25 forKey:@"max"];[s setProperty:@YES forKey:@"showValue"];[s setProperty:@NO forKey:@"isContinuous"];[items addObject:s];
 }else if([page isEqualToString:@"camera"]){
  [items addObject:[self group:@"Камера" footer:@"Стеклянное оформление верхней панели, панели режимов и нижних элементов штатной камеры. Полная новая раскладка iOS 26 ещё не перенесена."]];
  [items addObject:[self toggle:@"Стеклянные панели" key:@"NewOS.CameraEnabled" fallback:NO]];[items addObject:[self action:@"Параметры стекла камеры" selector:@selector(openCameraGlass)]];
 }else if([page isEqualToString:@"sounds"]){
  [items addObject:[self group:@"Звуки" footer:@"Авторские мягкие сигналы NewOS для блокировки и разблокировки. Это не пакет звуков Apple. Остальные системные сигналы, звонки и звук затвора сохраняются."]];
  [items addObject:[self toggle:@"Мягкие сигналы NewOS" key:@"NewOS.SoundsEnabled" fallback:NO]];
 }else if([page isEqualToString:@"performance"]){
  [items addObject:[self group:@"Плавность" footer:@"Lite ограничивает обновление движущихся бликов до 30 Гц и выключает движение бликов. Прирост FPS и расход батареи на устройстве ещё не измерены."]];
  [items addObject:[self toggle:@"Lite mode" key:@"NewOS.LiteMode" fallback:YES]];
 }else if([page isEqualToString:@"version"]){
  [items addObject:[self group:@"Версия на экране" footer:@"Меняет только строку версии на странице «Об устройстве». Реальная iOS 17, обновления и проверка совместимости приложений сохраняются."]];
  [items addObject:[self toggle:@"Показывать 26.7.3" key:@"NewOS.VersionDisplay" fallback:NO]];
 }
 _specifiers=[items copy];return _specifiers;
}
-(void)viewDidLoad{[super viewDidLoad];self.title=[self.specifier propertyForKey:@"NewOSPage"]?self.specifier.name:@"NewOS";self.view.tintColor=[UIColor colorWithRed:.13 green:.66 blue:.55 alpha:1];}
-(void)surface:(NSString*)identifier{
 LGPSurfaceController *controller=[[LGPSurfaceController alloc]initWithTitle:LGPrefsSurfaceTitle(identifier)subtitle:LGPrefsSurfaceSubtitle(identifier)tintColor:LGPrefsSurfaceTintColor(identifier)identifier:identifier items:LGPrefsSurfaceItems(identifier)];[self.navigationController pushViewController:controller animated:YES];
}
-(void)openDock{[self surface:LGPrefsSurfaceDock];}-(void)openFolders{[self surface:LGPrefsSurfaceFolderIcons];}
-(void)openLockscreen{[self surface:LGPrefsSurfaceLockscreen];}-(void)openControlCenter{[self surface:LGPrefsSurfaceControlCenter];}
-(void)openNotifications{[self surface:LGPrefsSurfaceNotifications];}-(void)openControls{[self surface:LGPrefsSurfaceGlobalControls];}
-(void)openIconGlass{[self surface:LGPrefsSurfaceAppIcons];}
-(void)openCameraGlass{LGPSurfaceController *controller=[[LGPSurfaceController alloc]initWithTitle:@"Камера" subtitle:@"NewOS · Liquid Glass" tintColor:self.view.tintColor identifier:@"NewOS.Camera"items:LGRendererItemsForHostPrefix(@"Camera")];[self.navigationController pushViewController:controller animated:YES];}
-(void)writeValues:(NSDictionary*)values{CFPreferencesSetMultiple((__bridge CFDictionaryRef)values,NULL,CFSTR("io.evolution.newos"),kCFPreferencesCurrentUser,kCFPreferencesAnyHost);CFPreferencesSynchronize(CFSTR("io.evolution.newos"),kCFPreferencesCurrentUser,kCFPreferencesAnyHost);CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),CFSTR("io.evolution.newos/Reload"),NULL,NULL,YES);LGReloadPreferences();[self reloadSpecifiers];}
-(void)applyPreset{[self writeValues:@{@"Global.Enabled":@YES,@"Dock.Enabled":@YES,@"Folder.Enabled":@YES,@"Clock.Enabled":@YES,@"AppIcons.Enabled":@YES,@"NewOS.IconMode":@0,@"NewOS.MotionEnabled":@YES,@"NewOS.AnimationScale":@.85,@"NewOS.CameraEnabled":@YES,@"Camera.Enabled":@YES,@"NewOS.VersionDisplay":@YES,@"NewOS.LiteMode":@YES,@"Specular.Motion.Enabled":@NO}];[self confirmRespring];}
-(void)chooseGlobalColor{self.globalColor=YES;[self chooseColor];}-(void)chooseIconColor{self.globalColor=NO;[self chooseColor];}
-(void)chooseColor{UIColorPickerViewController *picker=[UIColorPickerViewController new];picker.delegate=self;picker.supportsAlpha=NO;unsigned rgb=[LGReadPreference(@"NewOS.IconRGB",@0x75ded0)unsignedIntValue];picker.selectedColor=[UIColor colorWithRed:((rgb>>16)&255)/255. green:((rgb>>8)&255)/255. blue:(rgb&255)/255. alpha:1];[self presentViewController:picker animated:YES completion:nil];}
-(void)colorPickerViewControllerDidSelectColor:(UIColorPickerViewController*)picker{CGFloat r,g,b,a;if(![picker.selectedColor getRed:&r green:&g blue:&b alpha:&a])return;r=fmax(0,fmin(1,r));g=fmax(0,fmin(1,g));b=fmax(0,fmin(1,b));unsigned rgb=((unsigned)lround(r*255)<<16)|((unsigned)lround(g*255)<<8)|(unsigned)lround(b*255);NSMutableDictionary *values=[@{@"NewOS.IconRGB":@(rgb)}mutableCopy];if(!self.globalColor)values[@"NewOS.IconMode"]=@3;if(self.globalColor){NSString *light=[NSString stringWithFormat:@"#%06X33",rgb],*dark=[NSString stringWithFormat:@"#%06X40",rgb];for(size_t i=0;i<LGHostIdentifierCount;i++){NSString *prefix=[NSString stringWithUTF8String:kLGHostRegistry[i].preferencePrefix];values[[prefix stringByAppendingString:@".LightTintColor"]]=light;values[[prefix stringByAppendingString:@".DarkTintColor"]]=dark;}}[self writeValues:values];}
-(void)confirmRespring{UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Применить NewOS?"message:@"Перезапуск интерфейса завершит открытые системные экраны. Затем проверь выбранные модули."preferredStyle:UIAlertControllerStyleAlert];[alert addAction:[UIAlertAction actionWithTitle:@"Отмена"style:UIAlertActionStyleCancel handler:nil]];[alert addAction:[UIAlertAction actionWithTitle:@"Respring"style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),CFSTR("io.evolution.newos/Respring"),NULL,NULL,YES);}]];[self presentViewController:alert animated:YES completion:nil];}
-(void)openTelegram{[UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://t.me/NeooTechh"]options:@{}completionHandler:nil];}
-(void)openLicenses{UIViewController *page=[UIViewController new];page.title=@"Лицензии";UITextView *text=[[UITextView alloc]initWithFrame:page.view.bounds];text.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;text.editable=NO;text.dataDetectorTypes=UIDataDetectorTypeLink;text.font=[UIFont systemFontOfSize:14];NSMutableString *content=[@"NewOS — Неотеч.\n\nGlass engine: Liquid (Gl)ass by dylv / winaviation.\nhttps://github.com/winaviation-tweaks/liquidass\nLicense: CC BY-NC 4.0\nhttps://creativecommons.org/licenses/by-nc/4.0/\nAdapted from 3656bb1d3f09d3e1ed7ea5132ddf04a270934ea8.\n\n"mutableCopy];NSBundle *bundle=[NSBundle bundleForClass:self.class];for(NSString *name in @[@"LiquidGlass-CC-BY-NC-4.0.txt",@"Upstream-NOTICES.md",@"NewOS-MIT.txt"]){NSString *path=[bundle.resourcePath stringByAppendingPathComponent:[@"NewOSLicenses"stringByAppendingPathComponent:name]];NSString *license=[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL];if(license)[content appendFormat:@"\n%@\n%@\n",name,license];}text.text=content;[page.view addSubview:text];[self.navigationController pushViewController:page animated:YES];}
-(void)recoverRenderer{LGClearBackboardSafeMode();[self reloadSpecifiers];[self confirmRespring];}
-(void)confirmReset{UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Сбросить NewOS?"message:@"Будут сброшены только настройки NewOS."preferredStyle:UIAlertControllerStyleAlert];[alert addAction:[UIAlertAction actionWithTitle:@"Отмена"style:UIAlertActionStyleCancel handler:nil]];[alert addAction:[UIAlertAction actionWithTitle:@"Сбросить"style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action){LGResetAllPreferences();[self writeValues:@{@"Global.Enabled":@NO}];}]];[self presentViewController:alert animated:YES completion:nil];}
@end
