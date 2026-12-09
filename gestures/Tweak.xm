#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#include <stdlib.h>
#import "State.h"
#import "../shared/RuntimeGuard.h"
static id GPValue(id object,NSString *key){@try{return[object valueForKey:key];}@catch(NSException *exception){return nil;}}
static void GPButtons(UIView *view){if(!GPEnabled||!GPLockButtons)return;UIControl *flash=GPValue(view,@"flashlightButton"),*camera=GPValue(view,@"cameraButton");BOOL hasFlash=[flash isKindOfClass:UIControl.class],hasCamera=[camera isKindOfClass:UIControl.class];if(hasFlash)flash.hidden=!GPFlash;if(hasCamera)camera.hidden=!GPCamera;if(GPSwap&&hasFlash&&hasCamera&&flash.superview==camera.superview&&!CGRectIsEmpty(flash.frame)&&!CGRectIsEmpty(camera.frame)){CGRect original=flash.frame;flash.frame=camera.frame;camera.frame=original;}}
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
static BOOL GPQuickActionsReady(Class cls){return cls&&[cls isSubclassOfClass:UIView.class]&&EVMethodMatches(cls,@selector(_layoutQuickActionButtons),NO,EVVoid,NULL,0)&&EVMethodMatches(cls,@selector(_prototypingAllowsButtons),NO,EVBool,NULL,0);}
static void GPInstall(void){static BOOL modern=NO,legacy=NO,pill=NO;if(!GPEnabled)return;Class cls=objc_getClass("CSQuickActionsView");if(!modern&&GPQuickActionsReady(cls)){%init(GPModern);modern=YES;}cls=objc_getClass("SBDashBoardQuickActionsView");if(!legacy&&GPQuickActionsReady(cls)){%init(GPLegacy);legacy=YES;}cls=objc_getClass("MTLumaDodgePillView");if(!pill&&cls&&[cls isSubclassOfClass:UIView.class]&&EVMethodMatches(cls,@selector(setHidden:),NO,EVVoid,(EVType[]){EVBool},1)){%init(GPPill);pill=YES;}}
static void GPChanged(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){dispatch_async(dispatch_get_main_queue(),^{GPLoad();GPInstall();});}
static void GPRespring(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){dispatch_async(dispatch_get_main_queue(),^{exit(0);});}
%ctor{GPLoad();GPInstall();[NSNotificationCenter.defaultCenter addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){GPInstall();}];CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,GPChanged,CFSTR("io.evolution.gesturesplus/changed"),NULL,CFNotificationSuspensionBehaviorCoalesce);CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,GPRespring,CFSTR("io.evolution/respring"),NULL,CFNotificationSuspensionBehaviorCoalesce);}
