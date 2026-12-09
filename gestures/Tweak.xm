#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#include <stdlib.h>
#import "State.h"
@interface BSPlatform:NSObject
@end
static id GPValue(id object,NSString *key){@try{return[object valueForKey:key];}@catch(NSException *exception){return nil;}}
static void GPButtons(UIView *view){if(!GPEnabled||!GPLockButtons)return;UIControl *flash=GPValue(view,@"flashlightButton"),*camera=GPValue(view,@"cameraButton");CGFloat width=view.bounds.size.width,height=view.bounds.size.height;CGFloat bottom=view.safeAreaInsets.bottom;CGFloat y=height>200?height-bottom-82:MAX(0,(height-50)/2);CGFloat margin=MAX(24,width*.10);CGRect left=CGRectMake(margin,y,50,50),right=CGRectMake(width-margin-50,y,50,50);if([flash isKindOfClass:UIControl.class]){flash.hidden=!GPFlash;flash.frame=GPSwap?right:left;}if([camera isKindOfClass:UIControl.class]){camera.hidden=!GPCamera;camera.frame=GPSwap?left:right;}}
// Device type spoofing is deliberately removed after the confirmed SE 2
// status bar / Control Center regression. A replacement gesture path is pending.
%group GPModern
%hook CSQuickActionsView
- (BOOL)_prototypingAllowsButtons{return GPEnabled&&GPLockButtons?YES:%orig;}
- (void)_layoutQuickActionButtons{%orig;GPButtons((UIView *)self);}
%end
%end
%group GPLegacy
%hook SBDashBoardQuickActionsView
- (BOOL)_prototypingAllowsButtons{return GPEnabled&&GPLockButtons?YES:%orig;}
- (void)_layoutQuickActionButtons{%orig;GPButtons((UIView *)self);}
%end
%end
%group GPPill
%hook MTLumaDodgePillView
- (void)setHidden:(BOOL)hidden{%orig(GPEnabled&&GPBar?NO:hidden);}
%end
%end
static void GPInstall(void){static BOOL modern=NO,legacy=NO,pill=NO;Class cls=objc_getClass("CSQuickActionsView");if(!modern&&cls&&[cls instancesRespondToSelector:@selector(_layoutQuickActionButtons)]&&[cls instancesRespondToSelector:@selector(_prototypingAllowsButtons)]){%init(GPModern);modern=YES;}cls=objc_getClass("SBDashBoardQuickActionsView");if(!legacy&&cls&&[cls instancesRespondToSelector:@selector(_layoutQuickActionButtons)]&&[cls instancesRespondToSelector:@selector(_prototypingAllowsButtons)]){%init(GPLegacy);legacy=YES;}if(!pill&&objc_getClass("MTLumaDodgePillView")){%init(GPPill);pill=YES;}}
static void GPRespring(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){dispatch_async(dispatch_get_main_queue(),^{exit(0);});}
%ctor{GPLoad();%init;GPInstall();[NSNotificationCenter.defaultCenter addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){GPInstall();}];CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,GPChanged,CFSTR("io.evolution.gesturesplus/changed"),NULL,CFNotificationSuspensionBehaviorCoalesce);CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,GPRespring,CFSTR("io.evolution/respring"),NULL,CFNotificationSuspensionBehaviorCoalesce);}
