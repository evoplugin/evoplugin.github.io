#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
#import <mach-o/dyld.h>
#import "../shared/RuntimeGuard.h"
#import "../shared/StartupGuard.h"
#import "AnimationEngine.h"
#import "Scope.h"
#import "TransitionPolicy.h"

static CFStringRef const PADomain=CFSTR("io.evolution.parallelanimations");
static BOOL PAEnabled=NO,PAContinue=YES,PASoft=YES,PAHome=YES,PAApps=YES,PALegacyConflict=NO,PASawTransition=NO,PAHookReady=NO;
static BOOL PAParallel=YES,PANativeReady=NO;
static void PAInstallNative(void);
static double PADamping=.98;static NSUInteger PAStartupGeneration=0;
static const void *PAOwnerKey(void){return (const void*)NSSelectorFromString(@"evolutionParallelAnimationsOwnsMotion");}
static id PARead(NSString *key,id fallback){return CFBridgingRelease(CFPreferencesCopyAppValue((__bridge CFStringRef)key,PADomain))?:fallback;}
static void PAStatus(NSString *value){CFPreferencesSetAppValue(CFSTR("RuntimeStatus"),(__bridge CFStringRef)value,PADomain);CFPreferencesAppSynchronize(PADomain);}
static BOOL PAOldNewOSMotion(void){
    if(NSClassFromString(@"NewOSMotionCompatibility"))return NO;
    Boolean found=false;BOOL master=CFPreferencesGetAppBooleanValue(CFSTR("Global.Enabled"),CFSTR("io.evolution.newos"),&found);
    if(!found||!master||!CFPreferencesGetAppBooleanValue(CFSTR("NewOS.MotionEnabled"),CFSTR("io.evolution.newos"),NULL))return NO;
    for(uint32_t i=0;i<_dyld_image_count();i++){const char *name=_dyld_get_image_name(i);if(name&&strstr(name,"/liquidass.dylib"))return YES;}return NO;
}
static void PAClaim(void){
    BOOL enabled=PAHookReady&&PAEnabled&&!PALegacyConflict&&(PAContinue||PASoft||PAParallel)&&(PAHome||PAApps)&&!UIAccessibilityIsReduceMotionEnabled();
    objc_setAssociatedObject(CALayer.class,PAOwnerKey(),@(enabled),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void PAArm(void){
    CFPreferencesSetAppValue(CFSTR("StartupPending"),kCFBooleanTrue,PADomain);CFPreferencesAppSynchronize(PADomain);
    NSUInteger generation=++PAStartupGeneration;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,15*NSEC_PER_SEC),dispatch_get_main_queue(),^{if(generation==PAStartupGeneration)EVCleanStartup(PADomain);});
}
static void PAReload(void){
    PAInstallNative();BOOL wasEnabled=PAEnabled;CFPreferencesAppSynchronize(PADomain);PAEnabled=[PARead(@"Enabled",@NO)boolValue];
    PAParallel=[PARead(@"ParallelApps",@YES)boolValue];PAContinue=[PARead(@"Continuity",@YES)boolValue];PASoft=[PARead(@"SoftSprings",@YES)boolValue];
    PAHome=[PARead(@"HomeScreen",@YES)boolValue];PAApps=[PARead(@"AppTransitions",@YES)boolValue];PADamping=[PARead(@"Damping",@.98)doubleValue];
    PALegacyConflict=PAOldNewOSMotion();PASawTransition=NO;PAClaim();
    if(PAEnabled&&!wasEnabled)PAArm();if(!PAEnabled){++PAStartupGeneration;EVCleanStartup(PADomain);}
    PAStatus(!PAHookReady?@"Обработчик анимаций не подключён.":!PAEnabled?@"Выключен. Включи Enabled.":PALegacyConflict?@"Обнови NewOS до 0.1.0 Beta 4 или выключи его профиль анимаций, затем Respring.":UIAccessibilityIsReduceMotionEnabled()?@"Системное «Уменьшение движения» включено; эффекты сохранены нативными.":(PANativeReady?@"Подключены профиль движения и обработчик параллельных переходов iOS 17. Проверь переключение приложений.":@"Подключён профиль движения. Нативное параллельное переключение недоступно на этой версии / ABI."));
}
static void PAChanged(CFNotificationCenterRef c,void *o,CFStringRef n,const void *v,CFDictionaryRef i){dispatch_async(dispatch_get_main_queue(),^{PAReload();});}
static BOOL PALayerEligible(CALayer *layer){
    BOOL accepted=NO;for(CALayer *node=layer;node;node=node.superlayer){
        if(node.speed!=1||node.timeOffset!=0)return NO;
        id owner=node.delegate;if(![owner isKindOfClass:UIView.class])continue;UIView *view=owner;
        if(!view.window)return NO;
        if([view isKindOfClass:UIScrollView.class]){UIScrollView *scroll=(UIScrollView*)view;if(scroll.tracking||scroll.dragging||scroll.decelerating)return NO;}
        for(UIGestureRecognizer *gesture in view.gestureRecognizers)if(gesture.state==UIGestureRecognizerStateBegan||gesture.state==UIGestureRecognizerStateChanged)return NO;
        for(Class cls=view.class;cls&&cls!=UIView.class;cls=class_getSuperclass(cls)){
            NSString *name=NSStringFromClass(cls);if(PABlockedClassName(name))return NO;
            NSInteger role=PAClassRole(name);if((role==1&&PAHome)||(role==2&&PAApps))accepted=YES;
        }
    }return accepted;
}
static char PANativeContextKey;
@interface PANativeContextBox:NSObject
@property(nonatomic,weak) id context;
@end
@implementation PANativeContextBox @end
@interface SBFluidSwitcherViewController:UIViewController
-(BOOL)canInterruptActiveTransition;
-(void)performTransitionWithContext:(id)context animated:(BOOL)animated completion:(id)completion;
@end
static BOOL PAUnlocked(void){
 Class cls=NSClassFromString(@"SBLockScreenManager");SEL shared=NSSelectorFromString(@"sharedInstance");
 if(!EVMethodMatches(cls,shared,YES,EVObject,NULL,0))return NO;
 id manager=((id(*)(id,SEL))class_getMethodImplementation(object_getClass(cls),shared))(cls,shared);
 BOOL locked=YES;return PAGetBool(manager,NSSelectorFromString(@"isUILocked"),&locked)&&!locked;
}
static BOOL PAAllowNative(id context){
 return PAGate(PAEnabled,PALegacyConflict,NSThread.isMainThread,UIAccessibilityIsReduceMotionEnabled())&&PAParallel&&PAApps&&PAUnlocked()&&PAContextCanOverlap(context,NSClassFromString(@"SBWorkspaceApplicationSceneTransitionContext"));
}
%group PANativeTransitions
%hook SBFluidSwitcherViewController
-(void)performTransitionWithContext:(id)context animated:(BOOL)animated completion:(id)completion{
 PANativeContextBox *box=[PANativeContextBox new];box.context=animated?context:nil;
 objc_setAssociatedObject(self,&PANativeContextKey,box,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 if(animated&&PAAllowNative(context)){
  SEL setter=NSSelectorFromString(@"setPrefersTouchCancellationDisabled:");EVType args[]={EVBool};
  if(EVMethodMatches(object_getClass(context),setter,NO,EVVoid,args,1))((void(*)(id,SEL,BOOL))[context methodForSelector:setter])(context,setter,YES);
 }
 %orig; // Keep the exact native completion block and transaction lifecycle.
}
-(BOOL)canInterruptActiveTransition{
 BOOL original=%orig;if(original)return YES;
 PANativeContextBox *box=objc_getAssociatedObject(self,&PANativeContextKey);
 return PAAllowNative(box.context)?YES:original;
}
%end
%end
static void PAInstallNative(void){
 if(PANativeReady||NSProcessInfo.processInfo.operatingSystemVersion.majorVersion!=17)return;
 Class cls=NSClassFromString(@"SBFluidSwitcherViewController");EVType args[]={EVObject,EVBool,EVBlock};
 if(EVMethodMatches(cls,NSSelectorFromString(@"canInterruptActiveTransition"),NO,EVBool,NULL,0)&&EVMethodMatches(cls,NSSelectorFromString(@"performTransitionWithContext:animated:completion:"),NO,EVVoid,args,3)){
  %init(PANativeTransitions);PANativeReady=YES;
 }
}

%group PAAnimations
%hook CALayer
-(void)addAnimation:(CAAnimation*)animation forKey:(NSString*)key{
    if(!PAGate(PAEnabled,PALegacyConflict,NSThread.isMainThread,UIAccessibilityIsReduceMotionEnabled())||!PATimingEligible(animation)||!PALayerEligible(self)){%orig;return;}
    CFTimeInterval now=[self convertTime:CACurrentMediaTime() fromLayer:nil];
    if(!isfinite(now)||(animation.beginTime>0&&animation.beginTime>now+1./120.)){%orig;return;}
    CAAnimation *existing=key.length?[self animationForKey:key]:nil;
    if(existing.beginTime>0&&(now<existing.beginTime||now>existing.beginTime+existing.duration))existing=nil;
    CAAnimation *adjusted=PAAdaptNode(animation,existing,self.presentationLayer,PAContinue,PASoft,PADamping,0);
    if(adjusted!=animation&&!PASawTransition){PASawTransition=YES;PAStatus(@"Совместимый системный переход обработан. Параллельное переключение приложений на iOS 17 требует отдельной проверки на устройстве.");}
    %orig(adjusted,key);
}
%end
%end
@interface PARelaunchAction:NSObject
+(id)actionWithReason:(NSString*)reason options:(NSUInteger)options targetURL:(NSURL*)url;
@end
@interface PAService:NSObject
+(id)sharedService;-(void)sendActions:(NSSet*)actions withResult:(id)result;
@end
static void PARespring(CFNotificationCenterRef c,void *o,CFStringRef n,const void *v,CFDictionaryRef i){dispatch_async(dispatch_get_main_queue(),^{
    Class action=NSClassFromString(@"SBSRelaunchAction"),service=NSClassFromString(@"FBSSystemService");
    if(![action respondsToSelector:@selector(actionWithReason:options:targetURL:)]||![service respondsToSelector:@selector(sharedService)])return;
    id request=[action actionWithReason:@"ParallelAnimations" options:5 targetURL:nil],manager=[service sharedService];
    if(request&&[manager respondsToSelector:@selector(sendActions:withResult:)]){++PAStartupGeneration;EVCleanStartup(PADomain);[manager sendActions:[NSSet setWithObject:request]withResult:nil];}
});}
@interface PAAccessibilityObserver:NSObject @end
@implementation PAAccessibilityObserver
-(void)motionChanged:(NSNotification*)note{(void)note;PAReload();}
@end
%ctor{
    if(![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"])return;
    NSInteger major=NSProcessInfo.processInfo.operatingSystemVersion.majorVersion;if(major<12||major>18)return;
    EVRecoverStartup(PADomain);EVType pair[]={EVObject,EVObject};
    if(EVMethodMatches(CALayer.class,@selector(addAnimation:forKey:),NO,EVVoid,pair,2)){%init(PAAnimations);PAHookReady=YES;}
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,PAChanged,CFSTR("io.evolution.parallelanimations/changed"),NULL,CFNotificationSuspensionBehaviorCoalesce);
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,PAChanged,CFSTR("io.evolution.newos/Reload"),NULL,CFNotificationSuspensionBehaviorCoalesce);
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,PARespring,CFSTR("io.evolution.parallelanimations/Respring"),NULL,CFNotificationSuspensionBehaviorCoalesce);
    static PAAccessibilityObserver *observer;observer=[PAAccessibilityObserver new];
    [NSNotificationCenter.defaultCenter addObserver:observer selector:@selector(motionChanged:)name:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    dispatch_async(dispatch_get_main_queue(),^{PAReload();});
 [NSNotificationCenter.defaultCenter addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){if(!PANativeReady)PAInstallNative();}];
}

