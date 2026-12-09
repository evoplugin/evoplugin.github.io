// Evolution adaptation of Amber by PoomSmart. See ../LICENSE (MIT).
#import "../Header.h"
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "../RefreshPolicy.h"

@interface SBUIFlashlightController : NSObject
+ (instancetype)sharedInstance;
@property (assign) NSUInteger level;
- (void)_setFlashlightLevel:(float)level;
@end
@interface EvoAmberFlashlightDevice : NSObject
- (float)flashlightLevel;
- (BOOL)setFlashlightLevel:(float)level withError:(NSError **)error;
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
static void AmberInstallUIHooks(void);

// Only header taps get priority. Slider pans and outside taps keep their behavior.
@interface EvoAmberHeaderTap : UITapGestureRecognizer
@end
@implementation EvoAmberHeaderTap
- (BOOL)canBePreventedByGestureRecognizer:(UIGestureRecognizer *)other {
    return [other isKindOfClass:[UITapGestureRecognizer class]] ? NO : [super canBePreventedByGestureRecognizer:other];
}
- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)other {
    return [other isKindOfClass:[UITapGestureRecognizer class]] ? YES : [super canPreventGestureRecognizer:other];
}
@end

static BOOL AmberOwnsTouch(UITouch *touch) {
    for (UIView *view=touch.view; view; view=view.superview) {
        UIGestureRecognizer *tap=objc_getAssociatedObject(view,&AmberTapInstalledKey);
        if (tap.enabled) return YES;
    }
    return NO;
}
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
static void AmberReapplyCurrentBrightness(SBUIFlashlightController *controller) {
    if (!controller || ![controller respondsToSelector:@selector(level)] || ![controller respondsToSelector:@selector(setLevel:)]) return;
    NSUInteger originalLevel = controller.level;
    if (!originalLevel) return;
    EvoAmberFlashlightDevice *hardware = AmberValue(controller, @"_flashlight");
    if ([hardware respondsToSelector:@selector(flashlightLevel)]) {
        float original = hardware.flashlightLevel;
        float refresh = EvoAmberRefreshLevel(original);
        if (!refresh) return;
        // setLevel:sameValue is discarded by SpringBoard. Use its hardware
        // submission path so the ISP hooks run immediately; keep the slider's
        // integer level unchanged and restore the exact float, not level/4.
        if ([controller respondsToSelector:@selector(_setFlashlightLevel:)]) {
            [controller _setFlashlightLevel:refresh];
            [controller _setFlashlightLevel:original];
            return;
        }
        if ([hardware respondsToSelector:@selector(setFlashlightLevel:withError:)]) {
            [hardware setFlashlightLevel:refresh withError:nil];
            [hardware setFlashlightLevel:original withError:nil];
            return;
        }
    }
    // Legacy systems without an exposed float backend still receive a real
    // hardware transition. Never delay restoration or turn on an idle torch.
    controller.level = 0;
    controller.level = originalLevel;
}
static void AmberInstallTap(UIView *view, CCUIFlashlightBackgroundViewController *controller) {
    if (![view isKindOfClass:[UIView class]]) return;
    EvoAmberHeaderTap *tap=objc_getAssociatedObject(view,&AmberTapInstalledKey);
    if (!tap) {
        tap = [[EvoAmberHeaderTap alloc] initWithTarget:controller action:@selector(evolutionAmberTapped:)];
        tap.cancelsTouchesInView = YES;
        [view addGestureRecognizer:tap];
        objc_setAssociatedObject(view, &AmberTapInstalledKey, tap, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    tap.enabled=AmberEnabled();
    view.userInteractionEnabled = YES;
    view.accessibilityHint = @"Нажмите, чтобы сменить режим Amber+";
    for (UIView *ancestor=view; ancestor; ancestor=ancestor.superview) {
        for (UIGestureRecognizer *other in ancestor.gestureRecognizers) {
            if (other!=tap && ![other isKindOfClass:[EvoAmberHeaderTap class]] && [other isKindOfClass:[UITapGestureRecognizer class]]) {
                [other requireGestureRecognizerToFail:tap];
            }
        }
    }
}
static void AmberBindHeader(CCUIFlashlightBackgroundViewController *controller) {
    UIView *image=AmberValue(controller,@"_headerImageView");
    if (![image isKindOfClass:[UIImageView class]]) image=AmberValue(controller,@"_glyphImageView");
    AmberInstallTap(image,controller);
    AmberInstallTap(AmberValue(controller,@"_headerTitleLabel"),controller);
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
    NSString *title = AmberEnabled() ? [@"Режим: " stringByAppendingString:AmberModeName(mode)] : @"Amber+ выключен";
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
        AmberReapplyCurrentBrightness(flashlight);
        AmberRefresh(visibleAmberController, flashlight.level);
    });
}
%group AmberFlashlightUI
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
- (void)viewDidLayoutSubviews {
    %orig;
    AmberBindHeader(self);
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
    AmberReapplyCurrentBrightness(flashlight);
    [self _updateGlyphForFlashlightLevel:flashlight.level];
}
%end
%end

%group AmberContainerUI
%hook CCUIContentModuleContainerViewController
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldReceiveTouch:(UITouch *)touch {
    if ([recognizer isKindOfClass:[UITapGestureRecognizer class]] && AmberOwnsTouch(touch)) return NO;
    return %orig;
}
%end
%end

static void AmberInstallUIHooks(void) {
    // FlashlightModule.bundle is loaded lazily. Never initialize a Logos hook
    // against Nil in the SpringBoard constructor, or it will remain unhooked.
    static BOOL flashlightInstalled=NO, containerInstalled=NO;
    @synchronized([EvoAmberHeaderTap class]) {
        if (!flashlightInstalled && objc_getClass("CCUIFlashlightBackgroundViewController")) {
            %init(AmberFlashlightUI);
            flashlightInstalled=YES;
        }
        if (!containerInstalled && objc_getClass("CCUIContentModuleContainerViewController")) {
            %init(AmberContainerUI);
            containerInstalled=YES;
        }
    }
}

%hook CCUIModuleCollectionViewController
- (void)_populateModuleViewControllers {
    %orig;
    AmberInstallUIHooks();
}
%end

%ctor {
    %init;
    AmberInstallUIHooks();
    [[NSNotificationCenter defaultCenter] addObserverForName:NSBundleDidLoadNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(__unused NSNotification *notification) {
        AmberInstallUIHooks();
    }];
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, AmberPreferencesChanged, amberSettingsNotification, NULL, CFNotificationSuspensionBehaviorCoalesce);
}
