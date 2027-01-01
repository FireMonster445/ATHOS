// SimulatorEngine.mm - the JINSB engine is device-only (arm64e, kernel read/write), so the
// simulator build leaves App/Jinsb's sources out (EXCLUDED_SOURCE_FILE_NAMES); this supplies
// what SwiftUI calls from the bridging header.
#import <UIKit/UIKit.h>
#if TARGET_OS_SIMULATOR

static UIViewController *athos_placeholder(NSString *title) {
    UIViewController *vc = [UIViewController new];
    vc.title = title;
    UILabel *label = [UILabel new];
    label.text = @"SpringBoard injection runs on iPhone (arm64e).";
    label.textAlignment = NSTextAlignmentCenter;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [vc.view addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.centerXAnchor constraintEqualToAnchor:vc.view.centerXAnchor],
        [label.centerYAnchor constraintEqualToAnchor:vc.view.centerYAnchor],
    ]];
    return vc;
}
UIViewController *athos_main_controller(void) { return athos_placeholder(@"Log"); }
UIViewController *athos_tweaks_controller(void) { return athos_placeholder(@"Tweaks"); }
UIViewController *athos_sources_controller(void) { return athos_placeholder(@"Sources"); }
UIViewController *athos_apps_controller(void) { return athos_placeholder(@"Apps"); }
void athos_engine_prepare(void) {}
void athos_inject(void (^done)(BOOL ok)) { if (done) done(NO); }
BOOL athos_injected(void) { return NO; }
BOOL athos_keepalive(void) { return NO; }
void athos_remove_hooks(void) {}
void athos_respring(void) {}
#endif
