#import <UIKit/UIKit.h>
#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <CoreFoundation/CoreFoundation.h>
@interface TGUpdateBypassPrefsController:PSListController @end
@implementation TGUpdateBypassPrefsController
- (NSArray *)specifiers{if(!_specifiers)_specifiers=[self loadSpecifiersFromPlistName:@"Root" target:self];return _specifiers;}
- (void)viewDidLoad{[super viewDidLoad];self.title=@"TGUpdateBypass";}
- (id)readPreferenceValue:(PSSpecifier *)specifier{NSString *key=[specifier propertyForKey:@"key"];if(!key.length)return[specifier propertyForKey:@"default"];id value=CFBridgingRelease(CFPreferencesCopyAppValue((__bridge CFStringRef)key,CFSTR("io.evolution.tgupdatebypass")));return value?:[specifier propertyForKey:@"default"];}
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier{NSString *key=[specifier propertyForKey:@"key"];if(!key.length)return;CFPreferencesSetAppValue((__bridge CFStringRef)key,(__bridge CFPropertyListRef)value,CFSTR("io.evolution.tgupdatebypass"));CFPreferencesAppSynchronize(CFSTR("io.evolution.tgupdatebypass"));CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),CFSTR("io.evolution.tgupdatebypass/changed"),NULL,NULL,YES);}
- (void)openTelegram{NSURL *url=[NSURL URLWithString:@"https://t.me/NeooTechh"];UIApplication *app=UIApplication.sharedApplication;if([app respondsToSelector:@selector(openURL:options:completionHandler:)])[app openURL:url options:@{} completionHandler:nil];else[app openURL:url];}
- (void)showLicense{UIViewController *page=[UIViewController new];page.title=@"MIT License";UITextView *text=[[UITextView alloc]initWithFrame:page.view.bounds];text.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;text.editable=NO;text.font=[UIFont systemFontOfSize:14];NSString *path=[[NSBundle bundleForClass:self.class]pathForResource:@"LICENSE" ofType:@"txt"];text.text=[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL];[page.view addSubview:text];[self.navigationController pushViewController:page animated:YES];}
@end
