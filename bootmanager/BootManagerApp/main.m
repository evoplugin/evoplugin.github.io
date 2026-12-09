#import <UIKit/UIKit.h>
@interface BMNavigationController:UINavigationController @end
@implementation BMNavigationController
- (UIStatusBarStyle)preferredStatusBarStyle{return UIStatusBarStyleLightContent;}
@end
@interface BMAppDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation BMAppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    UIViewController *editor=[NSClassFromString(@"BootManagerPrefsController") new];
    UINavigationController *navigation=[[BMNavigationController alloc] initWithRootViewController:editor];
    navigation.navigationBar.barStyle=UIBarStyleBlack;navigation.navigationBar.barTintColor=UIColor.blackColor;navigation.navigationBar.tintColor=UIColor.whiteColor;navigation.navigationBar.translucent=NO;navigation.navigationBar.titleTextAttributes=@{NSForegroundColorAttributeName:UIColor.whiteColor};
    self.window=[[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];self.window.backgroundColor=UIColor.blackColor;self.window.rootViewController=navigation;[self.window makeKeyAndVisible];return YES;
}
@end
int main(int argc,char **argv){@autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass(BMAppDelegate.class));}}
