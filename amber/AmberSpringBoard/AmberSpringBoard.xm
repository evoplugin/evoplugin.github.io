// Evolution adaptation of Amber by PoomSmart. See ../LICENSE (MIT).
#import "../Header.h"
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

@interface SBUIFlashlightController : NSObject
+ (instancetype)sharedInstance;
@property (assign) NSUInteger level;
@end
@interface CCUIFlashlightBackgroundViewController : UIViewController
- (void)_updateGlyphForFlashlightLevel:(NSUInteger)level;
- (void)setHeaderTitle:(NSString *)title;
- (void)setHeaderGlyphImage:(UIImage *)image;
- (void)setGlyphImage:(UIImage *)image;
- (void)evolutionAmberTapped:(UITapGestureRecognizer *)recognizer;
@end
@interface UIImage (AmberPrivate)
- (UIImage *)_flatImageWithColor:(UIColor *)color;
+ (UIImage *)imageNamed:(NSString *)name inBundle:(NSBundle *)bundle;
@end

static char AmberTapInstalledKey;
static __weak CCUIFlashlightBackgroundViewController *visibleAmberController;
static NSString *AmberModeName(PSAmberMode mode) {
    switch (mode) {
        case PSAmberModeOrange: return @"Тёплый";
        case PSAmberModeBoth: return @"Все LED";
        default: return @"Холодный";
    }
}
static id AmberValue(id object, NSString *key) {
    @try { return [object valueForKey:key]; } @catch (__unused NSException *exception) { return nil; }
}
static void AmberInstallTap(UIView *view, CCUIFlashlightBackgroundViewController *controller) {
    if (![view isKindOfClass:[UIView class]] || objc_getAssociatedObject(view, &AmberTapInstalledKey)) return;
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:controller action:@selector(evolutionAmberTapped:)];
    tap.cancelsTouchesInView = YES;
    [view addGestureRecognizer:tap];
    view.userInteractionEnabled = YES;
    objc_setAssociatedObject(view, &AmberTapInstalledKey, tap, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    view.accessibilityHint = @"Нажмите, чтобы сменить режим Amber";
}
static void AmberRefresh(CCUIFlashlightBackgroundViewController *controller, NSUInteger level) {
    if (!controller) return;
    visibleAmberController = controller;
    UIImageView *image = AmberValue(controller, @"_headerImageView");
    if (![image isKindOfClass:[UIImageView class]]) image = AmberValue(controller, @"_glyphImageView");
    UILabel *label = AmberValue(controller, @"_headerTitleLabel");
    AmberInstallTap(image, controller);
    AmberInstallTap(label, controller);
    PSAmberMode mode = AmberCurrentMode();
    NSString *title = AmberEnabled() ? [@"Режим: " stringByAppendingString:AmberModeName(mode)] : @"Amber выключен";
    if ([controller respondsToSelector:@selector(setHeaderTitle:)]) [controller setHeaderTitle:title];
    if ([label isKindOfClass:[UILabel class]]) {
        label.text = title;
        label.adjustsFontSizeToFitWidth = YES;
        label.minimumScaleFactor = 0.7;
    }
    UIColor *color = [UIColor colorWithWhite:0.56 alpha:1];
    if (AmberEnabled() && mode == PSAmberModeDefault) color = [UIColor whiteColor];
    if (AmberEnabled() && mode == PSAmberModeOrange) color = [UIColor colorWithRed:1 green:0.62 blue:0.16 alpha:1];
    if ([image isKindOfClass:[UIImageView class]]) {
        image.tintColor = color;
        image.image = [image.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    }
}
static void AmberPreferencesChanged(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef info) {
    dispatch_async(dispatch_get_main_queue(), ^{
        CFPreferencesAppSynchronize(kDomain);
        AmberStoreMode(AmberCurrentMode());
        SBUIFlashlightController *flashlight = [objc_getClass("SBUIFlashlightController") sharedInstance];
        if ([flashlight respondsToSelector:@selector(setLevel:)]) flashlight.level = flashlight.level;
        AmberRefresh(visibleAmberController, flashlight.level);
    });
}
%hook CCUIFlashlightBackgroundViewController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    SBUIFlashlightController *flashlight = [objc_getClass("SBUIFlashlightController") sharedInstance];
    AmberRefresh(self, flashlight.level);
}
- (void)_updateGlyphForFlashlightLevel:(NSUInteger)level {
    %orig;
    AmberRefresh(self, level);
}
%new
- (void)evolutionAmberTapped:(UITapGestureRecognizer *)recognizer {
    if (recognizer.state != UIGestureRecognizerStateRecognized) return;
    SBUIFlashlightController *flashlight = [objc_getClass("SBUIFlashlightController") sharedInstance];
    if (!AmberEnabled()) { AmberRefresh(self, flashlight.level); return; }
    PSAmberMode current = AmberCurrentMode();
    unsigned mask = 0;
    for (int i=0; i<PSAmberModeCount; i++) if (AmberAllowsMode((PSAmberMode)i)) mask |= 1u << i;
    AmberStoreMode((PSAmberMode)EvoAmberNextMode(AmberEnabled(), mask, current));
    flashlight.level = flashlight.level;
    [self _updateGlyphForFlashlightLevel:flashlight.level];
}
%end
%ctor {
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, AmberPreferencesChanged, amberSettingsNotification, NULL, CFNotificationSuspensionBehaviorCoalesce);
}
