#import <UIKit/UIKit.h>
#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <CoreFoundation/CoreFoundation.h>
@interface EVO_CLASS:PSListController
@end
@implementation EVO_CLASS
- (NSArray *)specifiers{if(!_specifiers)_specifiers=[self loadSpecifiersFromPlistName:@"Root" target:self];return _specifiers;}
- (void)viewDidLoad{[super viewDidLoad];self.title=EVO_TITLE;if(@available(iOS 13.0,*))self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;self.view.backgroundColor=UIColor.blackColor;self.view.tintColor=UIColor.whiteColor;}
- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath{cell.backgroundColor=[UIColor colorWithWhite:.07 alpha:1];cell.textLabel.textColor=UIColor.whiteColor;cell.detailTextLabel.textColor=UIColor.lightGrayColor;if([cell.accessoryView isKindOfClass:UISwitch.class]){UISwitch *toggle=(UISwitch *)cell.accessoryView;toggle.onTintColor=[UIColor colorWithWhite:.3 alpha:1];toggle.thumbTintColor=UIColor.whiteColor;}}
- (id)readPreferenceValue:(PSSpecifier *)specifier{id key=[specifier propertyForKey:@"key"];if(![key isKindOfClass:NSString.class])return[specifier propertyForKey:@"default"];id value=CFBridgingRelease(CFPreferencesCopyAppValue((__bridge CFStringRef)key,EVO_DOMAIN));return value?:[specifier propertyForKey:@"default"];}
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier{NSString *key=[specifier propertyForKey:@"key"];if(!key.length)return;CFPreferencesSetAppValue((__bridge CFStringRef)key,(__bridge CFPropertyListRef)value,EVO_DOMAIN);CFPreferencesAppSynchronize(EVO_DOMAIN);NSString *name=[(__bridge NSString *)EVO_DOMAIN stringByAppendingString:@"/changed"];CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),(__bridge CFStringRef)name,NULL,NULL,YES);}
- (void)openTelegram{[UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://t.me/NeooTechh"] options:@{} completionHandler:nil];}
#ifdef EVO_CUSTOMIZE
- (void)openCustomize{CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),CFSTR("io.evolution.iconcustom/open"),NULL,NULL,YES);}
#endif
- (void)showLicense{UIViewController *page=[UIViewController new];page.title=@"MIT License";page.view.backgroundColor=UIColor.blackColor;UITextView *text=[[UITextView alloc]initWithFrame:page.view.bounds];text.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;text.backgroundColor=UIColor.blackColor;text.textColor=UIColor.whiteColor;text.editable=NO;text.font=[UIFont systemFontOfSize:14];NSString *path=[[NSBundle bundleForClass:self.class]pathForResource:@"LICENSE" ofType:@"txt"];text.text=[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL]?:@"MIT License — Copyright © 2026 Неотеч";[page.view addSubview:text];[self.navigationController pushViewController:page animated:YES];}
- (void)respring{UIAlertController *alert=[UIAlertController alertControllerWithTitle:EVO_TITLE message:@"Перезапустить оболочку для применения?" preferredStyle:UIAlertControllerStyleAlert];[alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];[alert addAction:[UIAlertAction actionWithTitle:@"Respring" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),CFSTR("io.evolution/respring"),NULL,NULL,YES);}]];[self presentViewController:alert animated:YES completion:nil];}
@end
