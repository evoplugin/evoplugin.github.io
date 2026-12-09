#import "ActionRouter.h"
#import <QuartzCore/QuartzCore.h>
#import "GesturePolicy.h"
#import "../shared/StartupGuard.h"

static BOOL GPReadFlag(id target,NSString *name,BOOL fallback) {
    SEL selector=NSSelectorFromString(name);
    if(!target||!EVMethodMatches([target class],selector,NO,EVBool,NULL,0))return fallback;
    NSInvocation *call=[NSInvocation invocationWithMethodSignature:[target methodSignatureForSelector:selector]];
    call.target=target;call.selector=selector;[call invoke];BOOL result=NO;[call getReturnValue:&result];return result;
}
static BOOL GPLocked(void){return GPReadFlag(GPShared(@"SBLockScreenManager"),@"isUILocked",YES);}
static BOOL GPPanelVisible(void){id cc=GPShared(@"SBControlCenterController");return GPReadFlag(cc,@"isVisible",NO)||GPReadFlag(cc,@"isPresented",NO);}
static BOOL GPPerformAction(GPAction action) {
    if(!GPEnabled||!GPGestures||GPLocked()||GPPanelVisible())return NO;
    if(action==GPHome){
        if(GPNoArguments(UIApplication.sharedApplication,@"_simulateHomeButtonPress"))return YES;
        return GPNoArguments(GPShared(@"SBUIController"),@"clickedMenuButton");
    }
    if(action==GPSwitcher){
        if(GPSwitcherCommand(GPShared(@"SBMainSwitcherController")))return YES;
        if(GPSwitcherCommand(GPShared(@"SBMainSwitcherViewController")))return YES;
        return GPNoArguments(GPShared(@"SBUIController"),@"handleMenuDoubleTap");
    }
    return NO;
}

@interface GPBarController:UIViewController <UIGestureRecognizerDelegate>
@property(nonatomic,strong) UIView *pill;
@property(nonatomic,strong) UILabel *feedback;
@property(nonatomic,strong) NSTimer *stateTimer,*holdTimer;
@property(nonatomic) GPTrack track;
@property(nonatomic) CGPoint lastPoint;
- (CGRect)activationRect;
- (void)refreshState;
@end
@interface GPBarWindow:UIWindow @end
@implementation GPBarWindow
- (BOOL)canBecomeKeyWindow{return NO;}
- (BOOL)_canBecomeKeyWindow{return NO;}
- (BOOL)_canAffectStatusBarAppearance{return NO;}
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    GPBarController *root=(GPBarController *)self.rootViewController;
    if(!GPEnabled||!GPGestures||GPLocked()||GPPanelVisible()||!CGRectContainsPoint(root.activationRect,point))return nil;
    return[super hitTest:point withEvent:event];
}
@end
static GPBarWindow *GPOverlay;
@implementation GPBarController
- (void)loadView{self.view=[[UIView alloc]initWithFrame:UIScreen.mainScreen.bounds];self.view.backgroundColor=UIColor.clearColor;}
- (void)viewDidLoad {
    [super viewDidLoad];self.pill=[UIView new];self.pill.backgroundColor=UIColor.whiteColor;self.pill.layer.cornerRadius=2.5;
    self.pill.layer.shadowColor=UIColor.blackColor.CGColor;self.pill.layer.shadowOpacity=.65;self.pill.layer.shadowRadius=2;self.pill.layer.shadowOffset=CGSizeZero;
    self.pill.isAccessibilityElement=YES;self.pill.accessibilityLabel=@"Gestures+ — Домой";self.pill.accessibilityHint=@"Свайп вверх — Домой. Свайп вверх с удержанием — переключатель приложений.";
    self.pill.accessibilityCustomActions=@[[[UIAccessibilityCustomAction alloc]initWithName:@"Домой" target:self selector:@selector(accessibleHome)],[[UIAccessibilityCustomAction alloc]initWithName:@"Переключатель приложений" target:self selector:@selector(accessibleSwitcher)]];
    [self.view addSubview:self.pill];
    self.feedback=[UILabel new];self.feedback.textColor=UIColor.whiteColor;self.feedback.backgroundColor=[UIColor colorWithWhite:0 alpha:.8];self.feedback.font=[UIFont systemFontOfSize:12];self.feedback.textAlignment=NSTextAlignmentCenter;self.feedback.layer.cornerRadius=10;self.feedback.clipsToBounds=YES;self.feedback.hidden=YES;[self.view addSubview:self.feedback];
    UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(pan:)];pan.maximumNumberOfTouches=1;pan.delegate=self;[self.view addGestureRecognizer:pan];
    UITapGestureRecognizer *doubleTap=[[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(doubleTap:)];doubleTap.numberOfTapsRequired=2;[self.view addGestureRecognizer:doubleTap];
    __weak GPBarController *weak=self;self.stateTimer=[NSTimer scheduledTimerWithTimeInterval:.35 repeats:YES block:^(NSTimer *timer){[weak refreshState];}];[self refreshState];
}
- (CGRect)activationRect{CGSize size=self.view.bounds.size;return CGRectMake((size.width-156)/2,size.height-26,156,26);}
- (void)viewDidLayoutSubviews{[super viewDidLayoutSubviews];CGSize size=self.view.bounds.size;self.pill.frame=CGRectMake((size.width-118)/2,size.height-10,118,5);self.feedback.frame=CGRectMake((size.width-270)/2,size.height-68,270,30);}
- (BOOL)shouldAutorotate{return YES;}
- (UIInterfaceOrientationMask)supportedInterfaceOrientations{return UIInterfaceOrientationMaskAllButUpsideDown;}
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures{return UIRectEdgeBottom;}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gesture{return GPEnabled&&GPGestures&&!GPLocked()&&!GPPanelVisible();}
- (void)refreshState {
    self.view.window.hidden=!GPEnabled||GPPanelVisible();self.pill.hidden=!GPBar;
    if(!GPEnabled||!GPGestures||GPLocked()||GPPanelVisible()){[self.holdTimer invalidate];self.holdTimer=nil;GPTrack state=self.track;state.active=0;self.track=state;self.pill.transform=CGAffineTransformIdentity;}
}
- (void)run:(GPAction)action {
    [self.holdTimer invalidate];self.holdTimer=nil;self.pill.transform=CGAffineTransformIdentity;
    if(GPPerformAction(action)){UISelectionFeedbackGenerator *feedback=[UISelectionFeedbackGenerator new];[feedback selectionChanged];return;}
    self.feedback.text=@"Системная команда недоступна";self.feedback.hidden=NO;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,2*NSEC_PER_SEC),dispatch_get_main_queue(),^{self.feedback.hidden=YES;});
}
- (void)sample:(BOOL)ended cancelled:(BOOL)cancelled {
    if(GPLocked()||GPPanelVisible())cancelled=YES;
    GPTrack state=self.track;GPAction action=GPAdvance(&state,self.lastPoint.x,self.lastPoint.y,NSProcessInfo.processInfo.systemUptime,ended,cancelled);self.track=state;
    if(action!=GPNone)[self run:action];
}
- (void)pan:(UIPanGestureRecognizer *)pan {
    self.lastPoint=[pan locationInView:self.view];
    if(pan.state==UIGestureRecognizerStateBegan){CGPoint translation=[pan translationInView:self.view];GPTrack state;GPBegin(&state,self.lastPoint.x-translation.x,self.lastPoint.y-translation.y,NSProcessInfo.processInfo.systemUptime);self.track=state;__weak GPBarController *weak=self;self.holdTimer=[NSTimer scheduledTimerWithTimeInterval:.04 repeats:YES block:^(NSTimer *timer){[weak sample:NO cancelled:NO];}];}
    else if(pan.state==UIGestureRecognizerStateChanged){self.pill.transform=CGAffineTransformMakeTranslation(0,MAX(-12,MIN(0,[pan translationInView:self.view].y*.12)));[self sample:NO cancelled:NO];}
    else if(pan.state==UIGestureRecognizerStateEnded||pan.state==UIGestureRecognizerStateCancelled||pan.state==UIGestureRecognizerStateFailed){[self sample:pan.state==UIGestureRecognizerStateEnded cancelled:pan.state!=UIGestureRecognizerStateEnded];[self.holdTimer invalidate];self.holdTimer=nil;self.pill.transform=CGAffineTransformIdentity;}
}
- (void)doubleTap:(UITapGestureRecognizer *)gesture{if(gesture.state==UIGestureRecognizerStateRecognized)[self run:GPSwitcher];}
- (BOOL)accessibleHome{if(!GPLocked())[self run:GPHome];return YES;}
- (BOOL)accessibleSwitcher{if(!GPLocked())[self run:GPSwitcher];return YES;}
- (void)dealloc{[_stateTimer invalidate];[_holdTimer invalidate];}
@end
static void GPSyncOverlay(void) {
    if(!NSThread.isMainThread){dispatch_async(dispatch_get_main_queue(),^{GPSyncOverlay();});return;}
    if(!GPEnabled){GPOverlay.hidden=YES;GPBarController *root=(GPBarController *)GPOverlay.rootViewController;[root.stateTimer invalidate];[root.holdTimer invalidate];GPOverlay=nil;return;}
    if(!GPOverlay){
        if(!UIApplication.sharedApplication.windows.count){dispatch_after(dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_SEC),dispatch_get_main_queue(),^{GPSyncOverlay();});return;}
        if(@available(iOS 13.0,*)){for(UIScene *scene in UIApplication.sharedApplication.connectedScenes){if([scene isKindOfClass:UIWindowScene.class]){GPOverlay=[[GPBarWindow alloc]initWithWindowScene:(UIWindowScene *)scene];break;}}}
        if(!GPOverlay)GPOverlay=[[GPBarWindow alloc]initWithFrame:UIScreen.mainScreen.bounds];
        GPOverlay.backgroundColor=UIColor.clearColor;GPOverlay.windowLevel=UIWindowLevelStatusBar+10;GPOverlay.rootViewController=[GPBarController new];
        // Never make this transparent, narrow input overlay the key window.
        GPOverlay.hidden=NO;
    }
    [(GPBarController *)GPOverlay.rootViewController refreshState];
}
