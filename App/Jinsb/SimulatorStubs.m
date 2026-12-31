// SimulatorStubs.m - the prebuilt arm64e tweak assembly is left out of the simulator build
// (EXCLUDED_SOURCE_FILE_NAMES in the target settings); this provides what the engine names.
#import <Foundation/Foundation.h>
#if TARGET_OS_SIMULATOR
int st_run(void) { return 0; }
void mw_createWindowForApp(NSString *bundle, NSString *scene) { (void)bundle; (void)scene; }
#endif
