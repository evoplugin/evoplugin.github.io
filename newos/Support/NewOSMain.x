#import <UIKit/UIKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
#import "Shared/LGSharedSupport.h"

@interface SBSRelaunchAction:NSObject
+(id)actionWithReason:(NSString*)reason options:(NSUInteger)options targetURL:(NSURL*)url;
@end
@interface FBSSystemService:NSObject
+(id)sharedService;
-(void)sendActions:(NSSet*)actions withResult:(id)result;
@end
@interface NewOSMotionCompatibility:NSObject @end
@implementation NewOSMotionCompatibility
+(BOOL)supportsParallelAnimations{return YES;}
@end
static NSUInteger NOSStartupGeneration=0;
static void NOSArm(void){
 if(!LG_globalEnabled())return;
 CFPreferencesSetAppValue(CFSTR("NewOS.StartupPending"),kCFBooleanTrue,CFSTR("io.evolution.newos"));CFPreferencesAppSynchronize(CFSTR("io.evolution.newos"));
 NSUInteger generation=++NOSStartupGeneration;
 dispatch_after(dispatch_time(DISPATCH_TIME_NOW,15*NSEC_PER_SEC),dispatch_get_main_queue(),^{if(generation!=NOSStartupGeneration)return;CFPreferencesSetAppValue(CFSTR("NewOS.StartupPending"),kCFBooleanFalse,CFSTR("io.evolution.newos"));CFPreferencesAppSynchronize(CFSTR("io.evolution.newos"));});
}
static void NOSReload(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){dispatch_async(dispatch_get_main_queue(),^{LGReloadPreferences();NOSArm();});}
static void NOSRespring(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){
 dispatch_async(dispatch_get_main_queue(),^{
  Class action=NSClassFromString(@"SBSRelaunchAction"),service=NSClassFromString(@"FBSSystemService");
  if(![action respondsToSelector:@selector(actionWithReason:options:targetURL:)]||![service respondsToSelector:@selector(sharedService)])return;
  id request=[action actionWithReason:@"NewOS" options:5 targetURL:nil];id manager=[service sharedService];
  if(request&&[manager respondsToSelector:@selector(sendActions:withResult:)]){
   ++NOSStartupGeneration;
   CFPreferencesSetAppValue(CFSTR("NewOS.StartupPending"),kCFBooleanFalse,CFSTR("io.evolution.newos"));
   CFPreferencesAppSynchronize(CFSTR("io.evolution.newos"));
   [manager sendActions:[NSSet setWithObject:request] withResult:nil];
  }
 });
}
%ctor{
 if(!LGIsSpringBoardProcess())return;
 Boolean exists=false;BOOL pending=CFPreferencesGetAppBooleanValue(CFSTR("NewOS.StartupPending"),CFSTR("io.evolution.newos"),&exists);
 if(exists&&pending){CFPreferencesSetAppValue(CFSTR("Global.Enabled"),kCFBooleanFalse,CFSTR("io.evolution.newos"));CFPreferencesSetAppValue(CFSTR("NewOS.StartupPending"),kCFBooleanFalse,CFSTR("io.evolution.newos"));CFPreferencesSetAppValue(CFSTR("NewOS.RecoveredStartup"),kCFBooleanTrue,CFSTR("io.evolution.newos"));CFPreferencesAppSynchronize(CFSTR("io.evolution.newos"));LGReloadPreferences();}
 CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,NOSReload,CFSTR("io.evolution.newos/Reload"),NULL,CFNotificationSuspensionBehaviorCoalesce);
 CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,NOSRespring,CFSTR("io.evolution.newos/Respring"),NULL,CFNotificationSuspensionBehaviorCoalesce);
 NOSArm();
}

