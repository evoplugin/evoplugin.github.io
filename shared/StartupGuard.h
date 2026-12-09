#ifndef EVOLUTION_STARTUP_GUARD_H
#define EVOLUTION_STARTUP_GUARD_H
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <dispatch/dispatch.h>
// Recover only our own preference. No device state or other tweaks are changed.
static inline BOOL EVRecoverStartup(CFStringRef domain) {
    CFPreferencesAppSynchronize(domain);
    Boolean exists=false;
    BOOL pending=CFPreferencesGetAppBooleanValue(CFSTR("StartupPending"),domain,&exists);
    if (!exists || !pending) return NO;
    CFPreferencesSetAppValue(CFSTR("Enabled"),kCFBooleanFalse,domain);
    CFPreferencesSetAppValue(CFSTR("StartupPending"),kCFBooleanFalse,domain);
    CFPreferencesSetAppValue(CFSTR("RecoveredStartup"),kCFBooleanTrue,domain);
    CFPreferencesAppSynchronize(domain);
    return YES;
}
static inline void EVCleanStartup(CFStringRef domain) {
    CFPreferencesSetAppValue(CFSTR("StartupPending"),kCFBooleanFalse,domain);
    CFPreferencesAppSynchronize(domain);
}
static inline void EVCleanProjectStartup(void) {
    EVCleanStartup(CFSTR("io.evolution.iconcustom"));
    EVCleanStartup(CFSTR("io.evolution.gesturesplus"));
}
static inline void EVArmStartup(CFStringRef domain) {
    CFPreferencesSetAppValue(CFSTR("StartupPending"),kCFBooleanTrue,domain);
    CFPreferencesAppSynchronize(domain);
    CFStringRef retained=(CFStringRef)CFRetain(domain);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,15*NSEC_PER_SEC),dispatch_get_main_queue(),^{EVCleanStartup(retained);CFRelease(retained);});
}
#endif
