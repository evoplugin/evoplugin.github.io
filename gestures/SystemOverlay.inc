#import "SystemInput.h"
#import "GesturePolicy.h"
#import "RevealPolicy.h"
#import <QuartzCore/QuartzCore.h>
#import <notify.h>
#import "../shared/StartupGuard.h"

static BOOL GPReadFlag(id target,NSString *name,BOOL fallback){SEL sel=NSSelectorFromString(name);if(!target||!EVMethodMatches([target class],sel,NO,EVBool,NULL,0))return fallback;NSInvocation *call=[NSInvocation invocationWithMethodSignature:[target methodSignatureForSelector:sel]];call.target=target;call.selector=sel;@try{[call invoke];BOOL result=NO;[call getReturnValue:&result];return result;}@catch(NSException *exception){return fallback;}}
static BOOL GPNotifyKnown=NO,GPNotifyLocked=YES;
static void GPSetupLockState(void){static int token=-1;int result=notify_register_dispatch("com.apple.springboard.lockstate",&token,dispatch_get_main_queue(),^(int changed){uint64_t value=1;if(notify_get_state(changed,&value)==NOTIFY_STATUS_OK){GPNotifyKnown=YES;GPNotifyLocked=value!=0;}});if(result==NOTIFY_STATUS_OK){uint64_t value=1;if(notify_get_state(token,&value)==NOTIFY_STATUS_OK){GPNotifyKnown=YES;GPNotifyLocked=value!=0;}}}
static BOOL GPLocked(void){return GPReadFlag(GPShared(@"SBLockScreenManager"),@"isUILocked",GPNotifyKnown?GPNotifyLocked:YES);}
static BOOL GPPanelVisible(void){id cc=GPShared(@"SBControlCenterController");return GPReadFlag(cc,@"isVisible",NO)||GPReadFlag(cc,@"isPresented",NO);}
static BOOL GPAvailable(void){return GPEnabled&&GPGestures&&!GPLocked()&&!GPPanelVisible();}
static void GPStatus(NSString *text){static NSString *previous;if([previous isEqual:text])return;previous=[text copy];CFPreferencesSetAppValue(CFSTR("RuntimeStatus"),(__bridge CFStringRef)text,CFSTR("io.evolution.gesturesplus"));CFPreferencesAppSynchronize(CFSTR("io.evolution.gesturesplus"));}
static BOOL GPPerformAction(GPAction action){if(!GPAvailable())return NO;if(action==GPHome)return GPNoArguments(UIApplication.sharedApplication,@"_simulateHomeButtonPress")||GPNoArguments(GPShared(@"SBUIController"),@"clickedMenuButton");if(action==GPControlCenter)return GPControlCenterCommand(GPShared(@"SBControlCenterController"));if(action==GPSwitcher)return GPSwitcherCommand(GPShared(@"SBMainSwitcherController"))||GPSwitcherCommand(GPShared(@"SBMainSwitcherViewController"))||GPNoArguments(GPShared(@"SBUIController"),@"handleMenuDoubleTap");return NO;}

@interface GPBarController:UIViewController<UIGestureRecognizerDelegate>
@property(nonatomic,strong) UIView *pill;
@property(nonatomic,strong) UILabel *feedback;
@property(nonatomic,strong) UIPanGestureRecognizer *edge;
@property(nonatomic,strong) id manager,identity;
@property(nonatomic,strong) NSTimer *stateTimer,*holdTimer;
@property(nonatomic) GPTrack track;
@property(nonatomic) GPReveal reveal;
@property(nonatomic) CGPoint lastPoint,startPoint;
@property(nonatomic) BOOL topGesture;
- (void)refreshState;
- (void)stop;
@end
static GPBarController *GPController;
@implementation GPBarController
- (void)loadView{self.view=[[UIView alloc]initWithFrame:UIScreen.mainScreen.bounds];self.view.backgroundColor=UIColor.clearColor;self.view.userInteractionEnabled=NO;self.view.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;}
- (void)viewDidLoad{
    [super viewDidLoad];self.pill=[UIView new];self.pill.backgroundColor=UIColor.whiteColor;self.pill.layer.cornerRadius=2.5;self.pill.alpha=0;
    self.pill.layer.shadowColor=UIColor.blackColor.CGColor;self.pill.layer.shadowOpacity=.5;self.pill.layer.shadowRadius=2;self.pill.layer.shadowOffset=CGSizeZero;[self.view addSubview:self.pill];
    self.pill.isAccessibilityElement=YES;self.pill.accessibilityLabel=@"Gestures+";
    self.pill.accessibilityCustomActions=@[[[UIAccessibilityCustomAction alloc]initWithName:@"Домой" target:self selector:@selector(accessibleHome)],[[UIAccessibilityCustomAction alloc]initWithName:@"Переключатель приложений" target:self selector:@selector(accessibleSwitcher)]];
    self.feedback=[UILabel new];self.feedback.font=[UIFont systemFontOfSize:12];self.feedback.textColor=UIColor.whiteColor;self.feedback.backgroundColor=[UIColor colorWithWhite:0 alpha:.8];self.feedback.textAlignment=NSTextAlignmentCenter;self.feedback.layer.cornerRadius=10;self.feedback.clipsToBounds=YES;self.feedback.hidden=YES;[self.view addSubview:self.feedback];
    self.edge=[[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(pan:)];self.edge.maximumNumberOfTouches=1;self.edge.delegate=self;self.edge.delaysTouchesBegan=NO;self.edge.delaysTouchesEnded=NO;
    __weak GPBarController *weak=self;self.stateTimer=[NSTimer timerWithTimeInterval:.25 repeats:YES block:^(NSTimer *timer){[weak refreshState];}];[NSRunLoop.mainRunLoop addTimer:self.stateTimer forMode:NSRunLoopCommonModes];
}
- (void)viewDidLayoutSubviews{[super viewDidLayoutSubviews];CGSize size=self.view.bounds.size;self.pill.frame=CGRectMake((size.width-118)/2,size.height-10,118,5);self.feedback.frame=CGRectMake((size.width-270)/2,size.height-66,270,30);}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldReceiveTouch:(UITouch *)touch{if(!GPAvailable())return NO;CGPoint point=[touch locationInView:recognizer.view];CGSize size=recognizer.view.bounds.size;if(size.width<100||size.height<100)size=UIScreen.mainScreen.bounds.size;int origin=GPInputOrigin(point.x,point.y,size.width,size.height);if(!origin)return NO;self.startPoint=point;self.topGesture=origin==2;return YES;}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)recognizer{if(!GPAvailable())return NO;CGPoint delta=[(UIPanGestureRecognizer *)recognizer translationInView:recognizer.view];return self.topGesture?(delta.y>6&&delta.y>fabs(delta.x)*1.2):(delta.y< -6&&-delta.y>fabs(delta.x)*1.2);}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)other{return recognizer==self.edge&&GPAvailable();}
- (void)refreshState{
    BOOL available=GPAvailable();if(!available){GPReveal reveal={0};self.reveal=reveal;GPTrack state=self.track;state.active=0;self.track=state;[self.holdTimer invalidate];self.holdTimer=nil;}
    BOOL visible=available&&GPBar&&GPBarVisible(self.reveal,NSProcessInfo.processInfo.systemUptime);CGFloat alpha=visible?1:0;
    if(self.pill.alpha!=alpha)[UIView animateWithDuration:.18 animations:^{self.pill.alpha=alpha;}];
}
- (void)run:(GPAction)action{
    [self.holdTimer invalidate];self.holdTimer=nil;self.pill.transform=CGAffineTransformIdentity;
    if(GPPerformAction(action)){GPStatus(@"Свайпы активны");UISelectionFeedbackGenerator *haptic=[UISelectionFeedbackGenerator new];[haptic selectionChanged];GPReveal reveal={0};self.reveal=reveal;[self refreshState];return;}
    GPStatus(@"Свайп получен, системная команда недоступна");self.feedback.text=@"Системная команда недоступна";self.feedback.hidden=NO;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,2*NSEC_PER_SEC),dispatch_get_main_queue(),^{self.feedback.hidden=YES;});
}
- (void)sample:(BOOL)ended cancelled:(BOOL)cancelled{if(self.topGesture){if(ended&&!cancelled&&self.lastPoint.y-self.startPoint.y>=45&&fabs(self.lastPoint.x-self.startPoint.x)<=75)[self run:GPControlCenter];return;}if(self.reveal.revealOnly)return;GPTrack state=self.track;GPAction action=GPAdvance(&state,self.lastPoint.x,self.lastPoint.y,NSProcessInfo.processInfo.systemUptime,ended,cancelled||!GPAvailable());self.track=state;if(action!=GPNone)[self run:action];}
- (void)pan:(UIPanGestureRecognizer *)pan{
    self.lastPoint=[pan locationInView:pan.view];double now=NSProcessInfo.processInfo.systemUptime;
    if(pan.state==UIGestureRecognizerStateBegan){GPStatus(@"Свайп получен");GPReveal reveal=self.reveal;GPRevealBegin(&reveal,now,GPBar&&!self.topGesture);self.reveal=reveal;CGPoint d=[pan translationInView:pan.view];GPTrack state;GPBegin(&state,self.lastPoint.x-d.x,self.lastPoint.y-d.y,now);self.track=state;
        if(!reveal.revealOnly&&!self.topGesture){__weak GPBarController *weak=self;self.holdTimer=[NSTimer timerWithTimeInterval:.04 repeats:YES block:^(NSTimer *timer){[weak sample:NO cancelled:NO];}];[NSRunLoop.mainRunLoop addTimer:self.holdTimer forMode:NSRunLoopCommonModes];}[self refreshState];
    }else if(pan.state==UIGestureRecognizerStateChanged){GPReveal reveal=self.reveal;if(!self.topGesture)GPRevealTouch(&reveal,now);self.reveal=reveal;self.pill.transform=CGAffineTransformMakeTranslation(0,MAX(-12,MIN(0,[pan translationInView:pan.view].y*.12)));[self sample:NO cancelled:NO];
    }else if(pan.state==UIGestureRecognizerStateEnded||pan.state==UIGestureRecognizerStateCancelled||pan.state==UIGestureRecognizerStateFailed){BOOL ended=pan.state==UIGestureRecognizerStateEnded;[self sample:ended cancelled:!ended];[self.holdTimer invalidate];self.holdTimer=nil;self.pill.transform=CGAffineTransformIdentity;if(ended&&self.reveal.revealOnly){GPReveal reveal=self.reveal;GPRevealTouch(&reveal,now);self.reveal=reveal;}[self refreshState];}
}
- (BOOL)accessibleHome{if(GPAvailable())[self run:GPHome];return YES;}
- (BOOL)accessibleSwitcher{if(GPAvailable())[self run:GPSwitcher];return YES;}
- (void)stop{self.edge.enabled=NO;if(self.manager)GPInputCall(self.manager,@"removeGestureRecognizer:fromDisplayWithIdentity:",self.edge,self.identity);self.manager=nil;self.identity=nil;[self.stateTimer invalidate];[self.holdTimer invalidate];[self.view removeFromSuperview];}
- (void)dealloc{[_stateTimer invalidate];[_holdTimer invalidate];}
@end
static void GPSyncOverlay(void){
    if(!NSThread.isMainThread){dispatch_async(dispatch_get_main_queue(),^{GPSyncOverlay();});return;}
    if(!GPEnabled||!GPGestures){[GPController stop];GPController=nil;GPStatus(@"Жесты выключены");return;}
    if(GPController.manager){[GPController refreshState];return;}
    if(!GPController){GPController=[GPBarController new];[GPController loadViewIfNeeded];}
    id screen=UIScreen.mainScreen;id identity=GPObject(screen,@"displayIdentity",nil,NO);if(!identity)identity=GPObject(GPObject(screen,@"displayConfiguration",nil,NO),@"identity",nil,NO);
    for(NSString *name in @[@"_UISystemGestureManager",@"FBSystemGestureManager"]){id manager=GPShared(name);if(!identity||!GPInputReady(manager))continue;if(GPInputCall(manager,@"addGestureRecognizer:toDisplayWithIdentity:",GPController.edge,identity)){id window=GPObject(manager,@"windowForSystemGesturesForDisplayWithIdentity:",identity,YES);if(![window isKindOfClass:UIWindow.class]){GPInputCall(manager,@"removeGestureRecognizer:fromDisplayWithIdentity:",GPController.edge,identity);continue;}GPController.manager=manager;GPController.identity=identity;CGRect bounds=((UIWindow *)window).bounds;if(bounds.size.width<100||bounds.size.height<100)bounds=UIScreen.mainScreen.bounds;GPController.view.frame=bounds;[(UIWindow *)window addSubview:GPController.view];GPStatus(@"Обработчик подключён. Свайпни снизу дважды.");[GPController refreshState];return;}}
    GPStatus(@"Системный обработчик пока недоступен");static BOOL scheduled=NO;if(!scheduled){scheduled=YES;dispatch_after(dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_SEC),dispatch_get_main_queue(),^{scheduled=NO;GPSyncOverlay();});}
}
