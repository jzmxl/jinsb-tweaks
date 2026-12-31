#import <UIKit/UIKit.h>
@interface S : UIResponder <UIWindowSceneDelegate> @property (strong) UIWindow *window; @end
@implementation S
- (void)scene:(UIScene *)s willConnectToSession:(UISceneSession *)x options:(UISceneConnectionOptions *)o { self.window = [[UIWindow alloc] initWithWindowScene:(id)s]; UIViewController *c = [UIViewController new]; c.view.backgroundColor = UIColor.systemTealColor;
    UILabel *l = [[UILabel alloc] initWithFrame:c.view.bounds]; l.autoresizingMask = 18; l.textAlignment = 1; l.font = [UIFont boldSystemFontOfSize:60]; l.text = NSBundle.mainBundle.infoDictionary[@"CFBundleName"]; [c.view addSubview:l]; self.window.rootViewController = c; [self.window makeKeyAndVisible]; }
@end
@interface A : UIResponder <UIApplicationDelegate> @end
@implementation A
- (UISceneConfiguration *)application:(UIApplication *)a configurationForConnectingSceneSession:(UISceneSession *)s options:(UISceneConnectionOptions *)o { UISceneConfiguration *c = [[UISceneConfiguration alloc] initWithName:nil sessionRole:s.role]; c.delegateClass = S.class; return c; }
@end
int main(int c, char **v) { @autoreleasepool { return UIApplicationMain(c, v, nil, @"A"); } }
