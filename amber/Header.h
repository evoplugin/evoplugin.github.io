#import <CoreFoundation/CoreFoundation.h>
#import <Foundation/Foundation.h>
#include "ModePolicy.h"

static CFStringRef const amberModeKey = CFSTR("PSLEDMode");
static CFStringRef const kDomain = CFSTR("com.apple.coremedia");
static CFStringRef const amberSettingsNotification = CFSTR("io.evolution.amber/preferenceschanged");
static CFStringRef const amberLEDChangedNotification = CFSTR("io.evolution.amber/ledchanged");
typedef NS_ENUM(int, PSAmberMode) {
    PSAmberModeDefault = 0,
    PSAmberModeOrange,
    PSAmberModeBoth,
    PSAmberModeCount
};
static inline BOOL AmberBool(CFStringRef key, BOOL fallback) {
    Boolean exists = false;
    Boolean result = CFPreferencesGetAppBooleanValue(key, kDomain, &exists);
    return exists ? result : fallback;
}
static inline BOOL AmberEnabled(void) { return AmberBool(CFSTR("PSAmberEnabled"), YES); }
static inline BOOL AmberAllowsMode(PSAmberMode mode) {
    BOOL white = AmberBool(CFSTR("PSAmberAllowWhite"), YES);
    BOOL warm = AmberBool(CFSTR("PSAmberAllowWarm"), YES);
    BOOL both = AmberBool(CFSTR("PSAmberAllowBoth"), YES);
    if (!white && !warm && !both) return mode == PSAmberModeDefault;
    switch (mode) {
        case PSAmberModeDefault: return white;
        case PSAmberModeOrange: return warm;
        case PSAmberModeBoth: return both;
        default: return NO;
    }
}
static inline PSAmberMode AmberCurrentMode(void) {
    NSInteger mode = CFPreferencesGetAppIntegerValue(amberModeKey, kDomain, NULL);
    unsigned mask = (AmberBool(CFSTR("PSAmberAllowWhite"), YES) ? 1u : 0u) |
                    (AmberBool(CFSTR("PSAmberAllowWarm"), YES) ? 2u : 0u) |
                    (AmberBool(CFSTR("PSAmberAllowBoth"), YES) ? 4u : 0u);
    return (PSAmberMode)EvoAmberMode(AmberEnabled(), mask, (int)mode);
}
static inline void AmberStoreMode(PSAmberMode mode) {
    CFNumberRef value = CFNumberCreate(NULL, kCFNumberIntType, &mode);
    CFPreferencesSetAppValue(amberModeKey, value, kDomain);
    CFPreferencesAppSynchronize(kDomain);
    CFRelease(value);
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), amberLEDChangedNotification, NULL, NULL, YES);
}
