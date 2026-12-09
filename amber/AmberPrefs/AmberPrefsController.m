#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <UIKit/UIKit.h>
#import "../Header.h"

@interface AmberPrefsController : PSListController
- (void)openTelegram;
@end
@implementation AmberPrefsController
- (NSArray *)specifiers {
    if (!_specifiers) _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    return _specifiers;
}
- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key.length) return [specifier propertyForKey:@"default"];
    id value = CFBridgingRelease(CFPreferencesCopyAppValue((__bridge CFStringRef)key, kDomain));
    return value ?: [specifier propertyForKey:@"default"];
}
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (![key hasPrefix:@"PSAmber"]) return;
    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, kDomain);
    CFPreferencesAppSynchronize(kDomain);
    AmberStoreMode(AmberCurrentMode());
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), amberSettingsNotification, NULL, NULL, YES);
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Amber+";
    if (@available(iOS 13.0, *)) self.view.tintColor = [UIColor labelColor];
    else self.view.tintColor = [UIColor blackColor];
}
- (void)openTelegram {
    [[UIApplication sharedApplication] openURL:[NSURL URLWithString:@"https://t.me/NeooTechh"] options:@{} completionHandler:nil];
}
@end
