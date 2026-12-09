#import "Common.h"
#import <CoreFoundation/CoreFoundation.h>

static UIWindow *BMWindow;
@interface BMStartupController : UIViewController
@end
@implementation BMStartupController
- (BOOL)prefersStatusBarHidden { return YES; }
- (void)dismissLogo { BMWindow.hidden=YES; BMWindow=nil; }
@end

static void BMShowStartupLogo(void) {
    NSDictionary *configuration = BMConfiguration([NSDictionary dictionaryWithContentsOfFile:[BM_DIRECTORY stringByAppendingPathComponent:@"active.plist"]]);
    if (![configuration[@"enabled"] boolValue] || BMWindow) return;
    NSString *path = [BM_DIRECTORY stringByAppendingPathComponent:@"active.png"];
    struct stat info; if (lstat(path.fileSystemRepresentation,&info)!=0 || !S_ISREG(info.st_mode) || info.st_size>16*1024*1024) return;
    UIImage *image=[UIImage imageWithContentsOfFile:path]; if(!image) return;
    BMStartupController *controller=[BMStartupController new]; controller.view.backgroundColor=UIColor.blackColor;
    UIImageView *logo=[[UIImageView alloc] initWithImage:image]; logo.contentMode=UIViewContentModeScaleAspectFill; logo.frame=UIScreen.mainScreen.bounds; logo.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    [controller.view addSubview:logo];
    [controller.view addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:controller action:@selector(dismissLogo)]];
    UIWindow *window=nil;
    if(@available(iOS 13.0,*)) for(UIScene *scene in UIApplication.sharedApplication.connectedScenes) { if([scene isKindOfClass:UIWindowScene.class]) { window=[[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene]; break; } }
    if(!window) window=[[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    window.frame=UIScreen.mainScreen.bounds; window.windowLevel=UIWindowLevelAlert+1; window.rootViewController=controller; window.hidden=NO; BMWindow=window;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(2.0*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        if(BMWindow!=window) return;
        [UIView animateWithDuration:.2 animations:^{window.alpha=0;} completion:^(BOOL finished){if(BMWindow==window){window.hidden=YES;BMWindow=nil;}}];
    });
}

%hook SpringBoard
- (void)applicationDidFinishLaunching:(id)application {
    %orig;
    dispatch_async(dispatch_get_main_queue(),^{ BMShowStartupLogo(); });
}
%end
