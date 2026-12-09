#import "../StartupGuard.h"
#include <assert.h>
#include <stdio.h>
int main(void){@autoreleasepool{
 NSString *name=[@"io.evolution.test." stringByAppendingString:NSUUID.UUID.UUIDString];CFStringRef domain=(__bridge CFStringRef)name;
 assert(!EVRecoverStartup(domain));CFPreferencesSetAppValue(CFSTR("Enabled"),kCFBooleanTrue,domain);EVArmStartup(domain);
 assert(EVRecoverStartup(domain));Boolean exists=false;assert(!CFPreferencesGetAppBooleanValue(CFSTR("Enabled"),domain,&exists)&&exists);
 assert(!EVRecoverStartup(domain));CFPreferencesSetAppValue(CFSTR("Enabled"),kCFBooleanTrue,domain);EVArmStartup(domain);EVCleanStartup(domain);
 assert(!EVRecoverStartup(domain));assert(CFPreferencesGetAppBooleanValue(CFSTR("Enabled"),domain,&exists));
 for(NSString *key in @[@"Enabled",@"StartupPending",@"RecoveredStartup"])CFPreferencesSetAppValue((__bridge CFStringRef)key,NULL,domain);
 CFPreferencesAppSynchronize(domain);puts("Startup guard: interrupted startup disables only this tweak; clean restart preserves its setting.");
}return 0;}
