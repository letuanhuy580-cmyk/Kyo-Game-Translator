#import "KGTDemoHostAppDelegate.h"
#import "../src/UI/KGTNonJailbreakCaptureViewController.h"

@implementation KGTDemoHostAppDelegate

- (BOOL)application:(UIApplication *)application
        didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    (void)application;
    (void)launchOptions;

    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    KGTNonJailbreakCaptureViewController *home = [[KGTNonJailbreakCaptureViewController alloc] init];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:home];
    navigation.navigationBar.prefersLargeTitles = NO;
    self.window.rootViewController = navigation;
    [self.window makeKeyAndVisible];
    return YES;
}

@end
