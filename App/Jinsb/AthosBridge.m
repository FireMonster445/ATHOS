// AthosBridge.m - what ATHOS' SwiftUI needs from the JINSB engine bundled in App/Jinsb.
#import <UIKit/UIKit.h>
#import "ViewController.h"
#import "Prefs.h"
#import "Sources.h"
#import "AppInject.h"
#import "Bridge.h"

@interface MainViewController (AthosBridge)
- (void)injectThen:(void (^)(void))done;
@end

UIViewController *athos_main_controller(void) { return MainViewController.shared; }
UIViewController *athos_tweaks_controller(void) { return [TweaksViewController new]; }
UIViewController *athos_sources_controller(void) { return [SourcesViewController new]; }
UIViewController *athos_apps_controller(void) { return [AppsViewController new]; }
void athos_engine_prepare(void) { prefs_keep_copy(); }

void athos_inject(void (^done)(BOOL ok)) {
    dispatch_async(dispatch_get_main_queue(), ^{
        MainViewController *c = MainViewController.shared;
        [c loadViewIfNeeded];
        [c injectThen:^{ if (done) done(g_rl_ready != 0); }];
    });
}
BOOL athos_injected(void) { return g_rl_ready != 0; }
BOOL athos_keepalive(void) { return g_rl_keepalive != 0; }
void athos_remove_hooks(void) { if (g_rl_ready) rl_hooks_remove_all(); }

static UIViewController *athos_top(void) {
    UIWindow *window = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes)
        if ([scene isKindOfClass:UIWindowScene.class]) {
            UIWindowScene *ws = (UIWindowScene *)scene;
            window = ws.keyWindow ?: ws.windows.firstObject;
            if (window) break;
        }
    UIViewController *vc = window.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    return vc;
}
void athos_respring(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *host = athos_top();
        if (host) respring_present(host);
    });
}
