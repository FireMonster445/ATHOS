//  ATHOS-Bridging-Header.h - the little of the JINSB engine that the SwiftUI app calls.
//  The engine's own headers are used by AthosEngine.m and the engine sources, not imported here.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// Log of the engine and of the injection (AthosEngine.m).
NSString *athos_log_text(void);
void athos_log(NSString *message);
void athos_log_clear(void);

// The injection (AthosEngine.m).
BOOL athos_engine_ready(void);
void athos_engine_prepare(void);                  // prefs_keep_copy, once at launch
void athos_engine_inject(void (^done)(BOOL ok));  // kernel session -> inject_bootstrap -> rl_start
void athos_engine_remove_hooks(void);

// Tweaks (TweakRT.m) and their settings (Prefs.m).
BOOL rl_tweak_on(NSString *name);
void rl_tweak_set(NSString *name, BOOL on);
void rl_tweak_switched(NSString *name, BOOL on);
void prefs_reset(NSString *tweak);

NS_ASSUME_NONNULL_END
