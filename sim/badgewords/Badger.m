// A tiny app with a real badge: BADGE=<n> in its environment.
#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>
@interface S : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation S
- (void)scene:(UIScene *)s willConnectToSession:(UISceneSession *)x options:(UISceneConnectionOptions *)o { self.window = [[UIWindow alloc] initWithWindowScene:(id)s]; UIViewController *c = [UIViewController new]; c.view.backgroundColor = UIColor.systemOrangeColor; self.window.rootViewController = c; [self.window makeKeyAndVisible];
    [UNUserNotificationCenter.currentNotificationCenter requestAuthorizationWithOptions:UNAuthorizationOptionBadge completionHandler:^(BOOL ok, NSError *e) { [UNUserNotificationCenter.currentNotificationCenter setBadgeCount:atoi(getenv("BADGE") ?: "0") withCompletionHandler:nil]; }]; }
@end
@interface A : UIResponder <UIApplicationDelegate>
@end
@implementation A
- (UISceneConfiguration *)application:(UIApplication *)a configurationForConnectingSceneSession:(UISceneSession *)s options:(UISceneConnectionOptions *)o { UISceneConfiguration *c = [[UISceneConfiguration alloc] initWithName:nil sessionRole:s.role]; c.delegateClass = S.class; return c; }
@end
int main(int c, char **v) { @autoreleasepool { return UIApplicationMain(c, v, nil, @"A"); } }
