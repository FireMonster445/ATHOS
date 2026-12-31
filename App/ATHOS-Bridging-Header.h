// What ATHOS' SwiftUI uses from the JINSB engine bundled in App/Jinsb.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

UIViewController * _Nonnull athos_main_controller(void);
UIViewController * _Nonnull athos_tweaks_controller(void);
UIViewController * _Nonnull athos_sources_controller(void);
UIViewController * _Nonnull athos_apps_controller(void);
void athos_engine_prepare(void);
void athos_inject(void (^ _Nonnull done)(BOOL ok));
BOOL athos_injected(void);
BOOL athos_keepalive(void);
void athos_remove_hooks(void);
void athos_respring(void);
