//  AthosEngine.m - the Injection button of ATHOS, on the engine of 34306's JINSB.
//
//  The process is JINSB's, unchanged:
//    1. kernel_run() opens a kernel read/write session from the Neural Engine primitive (Kernel.m, terminus/).
//       With it, inject_bootstrap() (Inject.m) borrows a thread of SpringBoard, installs a call channel on
//       SpringBoard's main queue (Pump.m) and an exception port for hooks. The kernel session then closes.
//    2. rl_start() (Bridge.m) starts the hook thread, the compiled tweaks (TweakRT.m, Tweaks/*.s) and the
//       JavaScript engine (Script.m / Resident.m, resident.js from stay.json).
//  Everything above the kernel session - messages, objects, hooks, settings - goes through Bridge.m and Hook.m.
#import <UIKit/UIKit.h>
#import <pthread.h>
#import <stdatomic.h>
#import <signal.h>
#import <fcntl.h>
#import <stdio.h>
#import <string.h>
#import <sys/stat.h>
#import <sys/sysctl.h>

#import "Kernel.h"
#import "Inject.h"
#import "Bridge.h"
#import "Prefs.h"
#import "Script.h"
#import "AppInject.h"

NSString *const AthosLogDidChange = @"AthosLogDidChange";
static NSMutableString *gLog;
static FILE *gLogFile;
static pthread_mutex_t gLogLock = PTHREAD_MUTEX_INITIALIZER;
static _Atomic int gInjecting;

static NSString *athos_docs(void) {
    return NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
}

// The engine logs through app_log() (Inject.m, Pump.m, Kernel.m, Bridge.m).
void app_log(const char *line) {
    if (!line) return;
    pthread_mutex_lock(&gLogLock);
    if (!gLog) gLog = [NSMutableString string];
    if (gLogFile && ftell(gLogFile) > 2000000) { fclose(gLogFile); gLogFile = NULL; }
    if (!gLogFile) {
        gLogFile = fopen([athos_docs() stringByAppendingPathComponent:@"athos_log.txt"].fileSystemRepresentation, "a");
        if (gLogFile) fseek(gLogFile, 0, SEEK_END);
    }
    if (gLogFile) {
        fprintf(gLogFile, "%s\n", line);
        fflush(gLogFile);
        if (!strncmp(line, "[INJ]", 5) || !strncmp(line, "[K]", 3) || !strncmp(line, "===", 3)) fcntl(fileno(gLogFile), F_FULLFSYNC);
    }
    pthread_mutex_unlock(&gLogLock);
    NSLog(@"[athos] %s", line);
    NSString *s = [NSString stringWithUTF8String:line] ?: @"(non-utf8 line)";
    @synchronized (gLog) {
        [gLog appendFormat:@"%@\n", s];
        if (gLog.length > 1500000) [gLog deleteCharactersInRange:NSMakeRange(0, 500000)];
    }
    dispatch_async(dispatch_get_main_queue(), ^{ [NSNotificationCenter.defaultCenter postNotificationName:AthosLogDidChange object:nil]; });
}

void athos_log(NSString *message) {
    if (message) app_log(message.UTF8String);
}

NSString *athos_log_text(void) {
    if (!gLog) return @"";
    @synchronized (gLog) { return [gLog copy]; }
}

void athos_log_clear(void) {
    @synchronized (gLog) { [gLog setString:@""]; }
    athos_log(@"");
}

// ---------------- the injection ----------------
BOOL athos_engine_ready(void) { return g_rl_ready != 0; }

static void athos_set_pref(NSString *key, BOOL on) {
    [NSUserDefaults.standardUserDefaults setBool:on forKey:key];
    CFPreferencesAppSynchronize(kCFPreferencesCurrentApplication);
}

static void athos_inject_hook(void) {
    int r = inject_bootstrap();
    app_log(r == 2 ? "[INJ] RESULT: target threads armed"
          : r ? "[INJ] RESULT: bootstrap failed"
              : "[INJ] RESULT: SpringBoard call channel ready");
}

void athos_engine_prepare(void) { prefs_keep_copy(); }

void athos_engine_inject(void (^done)(BOOL ok)) {
    if (!done) return;
    if (g_rl_ready) { dispatch_async(dispatch_get_main_queue(), ^{ done(YES); }); return; }
    if (atomic_exchange(&gInjecting, 1)) { dispatch_async(dispatch_get_main_queue(), ^{ done(NO); }); return; }
    prefs_keep_copy();
    athos_set_pref(@"injectUnsettled", YES);
    UIApplication *application = UIApplication.sharedApplication;
    NSString *system = UIDevice.currentDevice.systemVersion ?: @"";
    application.idleTimerDisabled = YES;
    char model[32] = {0}, build[32] = {0}; size_t n = sizeof model - 1;
    sysctlbyname("hw.machine", model, &n, NULL, 0); n = sizeof build - 1;
    sysctlbyname("kern.osversion", build, &n, NULL, 0);
    NSString *machine = [NSString stringWithUTF8String:model] ?: @"?";
    NSString *osbuild = [NSString stringWithUTF8String:build] ?: @"?";
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ @autoreleasepool {
        rl_log(@"[INFO] %@, iOS %@ (%@)", machine, system, osbuild);
        kernel_run(athos_inject_hook);
        BOOL ok = g_inj_ready && rl_start() == 0;
        if (ok) {
            rl_keepalive();
            app_log("=== ready ===");
            rl_log(@"[ATHOS] tweaks run in SpringBoard: keep ATHOS open in the background until a respring or until it is closed.");
        } else {
            app_log("=== done ===");
        }
        atomic_store(&gInjecting, 0);
        dispatch_async(dispatch_get_main_queue(), ^{
            application.idleTimerDisabled = ok && !g_rl_keepalive;
            if (!ok) { athos_set_pref(@"injectUnsettled", NO); done(NO); return; }
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 60 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
                if (inj_target_alive()) athos_set_pref(@"injectUnsettled", NO);
            });
            done(YES);
        });
    } });
}

void athos_engine_remove_hooks(void) {
    if (g_rl_ready) rl_hooks_remove_all();
}

// ---------------- apps (AppInject.m is not part of this build) ----------------
// KeyboardStyle.m asks whether InputUI runs its tweaks and calls into apps; both are out of scope here,
// so the keyboard tweak applies its look through the script it sends to the keyboard's own script engine
// as soon as an app engine exists. Until then it stays in ATHOS's own SpringBoard tweak.
NSString *const KeyboardApp = @"com.apple.InputUI";
BOOL app_is_running_tweaks(NSString *bundle) { return NO; }
BOOL app_is_entering(void) { return NO; }
void app_each_running(void (^each)(NSString *bundle, int pid)) { }
void app_inject(NSString *bundle, void (^done)(NSString *error)) {
    if (!done) return;
    dispatch_async(dispatch_get_main_queue(), ^{ done(@"Apps are not entered in this build."); });
}
NSString *app_eval_in(NSString *bundle, NSString *code) { return @"not entered"; }
void tweak_script_set_active(NSString *identifier, BOOL on) { script_set_active(identifier, on); }
BOOL tweak_script_is_running(NSString *identifier) { return script_is_running(identifier); }
BOOL tweak_script_is_loaded(NSString *identifier) { return script_is_loaded(identifier); }
