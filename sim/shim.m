// A stand-in for jinsb in the iOS simulator. Loaded into the simulator's own SpringBoard (DYLD_INSERT_LIBRARIES), it
// runs tweak.js there with jinsb's script functions. Test tool only: it cannot be used on an iPhone.
//   /tmp/sbrig/cmd.js -> evaluated in the tweak's context, the answer goes to /tmp/sbrig/out.txt; log: /tmp/sbrig/log.txt
#import <UIKit/UIKit.h>
#import <JavaScriptCore/JavaScriptCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <sys/utsname.h>
#pragma clang diagnostic ignored "-Wformat-security"

@interface RLProxy : NSObject
@property (nonatomic) uint64_t remote;
@end
@implementation RLProxy
@end
static RLProxy *rl_as_proxy(id o) { return nil; }
static const char *rl_refused;
static Class rl_getClass(const char *n) { return objc_getClass(n); }
static id rl_object_for_pointer(const void *p) { return (__bridge id)p; }
static int rl_sel_family(const char *s) {
    while (*s == '_') s++; static const char *fam[] = { "alloc", "new", "copy", "mutableCopy", "init" };
    for (int i = 0; i < 5; i++) { size_t n = strlen(fam[i]); if (!strncmp(s, fam[i], n) && !islower((unsigned char)s[n])) return i == 4 ? 2 : 1; }
    return 0;
}
#define DIR_ @"/tmp/sbrig/"
static void rl_log(NSString *f, ...) {
    va_list ap; va_start(ap, f); NSString *s = [[NSString alloc] initWithFormat:f arguments:ap]; va_end(ap);
    FILE *o = fopen("/tmp/sbrig/log.txt", "a"); if (o) { fprintf(o, "%.2f %s\n", CACurrentMediaTime(), s.UTF8String); fclose(o); }
}
static void fail(JSContext *c, NSString *format, ...) {
    va_list ap; va_start(ap, format); NSString *m = [[NSString alloc] initWithFormat:format arguments:ap]; va_end(ap);
    c.exception = [JSValue valueWithNewErrorFromMessage:m inContext:c];
}
@interface JSBox : NSObject
@property (nonatomic, strong) id obj;
@end
@implementation JSBox
@end
#include "engine_values.inc"
#include "engine_prelude.inc"

static JSContext *gC; static NSMutableDictionary *gPrefs; static BOOL gActive = YES; static NSMutableArray *gPF, *gSW, *gGone, *gKeep;
static int gHookCalls; static double gHookTime;
static void report(NSString *what) { if (gC.exception) { rl_log(@"[JS ERROR] %@: %@ (line %@)", what, gC.exception, gC.exception[@"line"]); gC.exception = nil; } }

static JSValue *run_hook(JSValue *fn, id self_, NSArray *args, id orig, NSString *name) {
    double t = CACurrentMediaTime(); gHookCalls++;
    NSMutableArray *a = [NSMutableArray arrayWithObjects:obj_to_js(self_, gC), [JSValue valueWithObject:orig inContext:gC], nil]; [a addObjectsFromArray:args];
    JSValue *r = [fn callWithArguments:a]; report(name); gHookTime += CACurrentMediaTime() - t; return r;
}
static BOOL hook(NSString *cn, NSString *sn, JSValue *fn) {
    Class k = objc_getClass(cn.UTF8String); SEL s = sel_registerName(sn.UTF8String); Method m = k ? class_getInstanceMethod(k, s) : NULL;
    if (!m) { rl_log(@"[JS] hook: -[%@ %@] does not exist", cn, sn); return NO; }
    IMP o = method_getImplementation(m); const char *ty = method_getTypeEncoding(m); IMP n = NULL; [gKeep addObject:fn];
    char rt[8]; method_getReturnType(m, rt, 8); char at[64] = ""; unsigned na = method_getNumberOfArguments(m); if (na == 3) method_getArgumentType(m, 2, at, 64);
    if (*rt == 'v' && na == 2) n = imp_implementationWithBlock(^(id x) { if (!gActive) { ((void (*)(id, SEL))o)(x, s); return; } run_hook(fn, x, @[], ^{ ((void (*)(id, SEL))o)(x, s); }, sn); });
    else if (*rt == 'v' && na == 3 && *at == 'B') n = imp_implementationWithBlock(^(id x, BOOL b) { if (!gActive) { ((void (*)(id, SEL, BOOL))o)(x, s, b); return; } run_hook(fn, x, @[@(b)], ^{ ((void (*)(id, SEL, BOOL))o)(x, s, b); }, sn); });
    else if (*rt == 'v' && na == 3 && !strncmp(at, "{CGRect", 7)) n = imp_implementationWithBlock(^(id x, CGRect f) { void (*of)(id, SEL, CGRect) = (void *)o; if (!gActive) { of(x, s, f); return; } __block BOOL called = NO;
        run_hook(fn, x, @[@[@(f.origin.x), @(f.origin.y), @(f.size.width), @(f.size.height)]], ^{ JSValue *g = [JSContext currentArguments].firstObject; called = YES; of(x, s, g ? CGRectMake([g[0] toDouble], [g[1] toDouble], [g[2] toDouble], [g[3] toDouble]) : f); }, sn); if (!called) of(x, s, f); });
    else if (*rt == 'v' && na == 3 && !strncmp(at, "{CGSize", 7)) n = imp_implementationWithBlock(^(id x, CGSize f) { void (*of)(id, SEL, CGSize) = (void *)o; if (!gActive) { of(x, s, f); return; } __block BOOL called = NO;
        run_hook(fn, x, @[@[@(f.width), @(f.height)]], ^{ JSValue *g = [JSContext currentArguments].firstObject; called = YES; of(x, s, g ? CGSizeMake([g[0] toDouble], [g[1] toDouble]) : f); }, sn); if (!called) of(x, s, f); });
    else { rl_log(@"[SHIM] hook of %@ (%s) is not supported here", sn, ty); return NO; }
    class_replaceMethod(k, s, n, ty); return YES;
}
static void walk(UIView *v, Class k, NSMutableArray *out) { if ([v isKindOfClass:k]) [out addObject:v]; for (UIView *s in v.subviews) walk(s, k, out); }
static NSArray *find(NSString *n) {
    Class k = objc_getClass(n.UTF8String); NSMutableArray *a = [NSMutableArray array]; if (!k) return a;
    NSArray *w = ((id (*)(id, SEL, BOOL, BOOL))objc_msgSend)(UIWindow.class, sel_registerName("allWindowsIncludingInternalWindows:onlyVisibleWindows:"), YES, NO);
    for (UIWindow *x in w) walk(x, k, a); return a;
}
static NSString *methods(NSString *cn, NSString *filter) {
    NSMutableString *s = [NSMutableString string]; Class k = objc_getClass(cn.UTF8String); if (!k) return @"no such class";
    for (Class c = k; c && c != UIView.class && c != NSObject.class && c != UIScrollView.class; c = class_getSuperclass(c)) { [s appendFormat:@"%s\n", class_getName(c)];
        unsigned n = 0; Method *m = class_copyMethodList(c, &n); for (unsigned i = 0; i < n; i++) { NSString *x = @(sel_getName(method_getName(m[i]))); if (!filter.length || [x rangeOfString:filter options:NSRegularExpressionSearch | NSCaseInsensitiveSearch].location != NSNotFound) [s appendFormat:@"  %@  %s\n", x, method_getTypeEncoding(m[i])]; } free(m); }
    return s;
}
static void make_context(void) {
    JSContext *c = gC = [JSContext new]; gPF = [NSMutableArray array]; gSW = [NSMutableArray array]; gGone = [NSMutableArray array]; gKeep = [NSMutableArray array];
    c.exceptionHandler = ^(JSContext *cc, JSValue *e) { cc.exception = e; };
    c[@"__log"] = ^(NSString *l) { rl_log(@"[JS] %@", l); };
    c[@"__send"] = ^JSValue *(JSValue *t, NSString *n, JSValue *a) { return send([JSContext currentContext], t, n, a); };
    c[@"__cls"] = ^JSValue *(NSString *n) { return obj_to_js((id)objc_getClass(n.UTF8String), gC); };
    c[@"__hook"] = ^BOOL(NSString *a, NSString *b, JSValue *f) { return hook(a, b, f); };
    c[@"__always"] = ^JSValue *(NSString *cn, NSString *sn, int one) { Class k = objc_getClass(cn.UTF8String); SEL s = sel_registerName(sn.UTF8String); Method m = k ? class_getInstanceMethod(k, s) : NULL;
        if (!m) { rl_log(@"[JS] always: %@ %@ does not exist", cn, sn); return nil; }
        IMP o = method_getImplementation(m), n = imp_implementationWithBlock(^uintptr_t(id x) { return one; }); const char *ty = method_getTypeEncoding(m); class_replaceMethod(k, s, n, ty);
        return [JSValue valueWithObject:^(BOOL on) { class_replaceMethod(k, s, on ? n : o, ty); } inContext:[JSContext currentContext]]; };
    c[@"__views"] = ^JSValue *(NSString *n) { JSValue *a = [JSValue valueWithNewArrayInContext:gC]; NSUInteger i = 0; for (id v in find(n)) a[i++] = obj_to_js(v, gC); return a; };
    c[@"__pref"] = ^JSValue *(NSString *k) { return obj_to_js(gPrefs[k], gC); };
    c[@"__onPrefs"] = ^(JSValue *f) { [gPF addObject:f]; };
    c[@"__onSwitch"] = ^(JSValue *f) { [gSW addObject:f]; };
    c[@"__gone"] = ^(JSValue *t, NSString *s, double a) { id o = js_to_obj(t); if (o) [gGone addObject:@[o, s, @(a)]]; };
    c[@"__after"] = ^JSValue *(double s, JSValue *f, BOOL again) { dispatch_after(dispatch_time(0, s * 1e9), dispatch_get_main_queue(), ^{ if (gActive) [f callWithArguments:@[]]; report(@"after"); }); return nil; };
    struct utsname u; uname(&u); CGRect b = UIScreen.mainScreen.bounds;
    c[@"device"] = @{ @"model": @(getenv("SIMULATOR_MODEL_IDENTIFIER") ?: "?"), @"system": UIDevice.currentDevice.systemVersion, @"width": @(b.size.width), @"height": @(b.size.height), @"scale": @(UIScreen.mainScreen.scale), @"duo": @NO };
    // for the tests only
    c[@"rigPref"] = ^(NSString *k, JSValue *v) { gPrefs[k] = v.toObject; for (JSValue *f in gPF) [f callWithArguments:@[]]; report(@"onPrefs"); };
    c[@"rigSwitch"] = ^(BOOL on) { if (on) gActive = YES; for (JSValue *f in gSW) [f callWithArguments:@[@(on)]]; report(@"onSwitch"); gActive = on; };
    c[@"rigDie"] = ^{ gActive = NO; for (NSArray *g in gGone) ((void (*)(id, SEL, NSUInteger))objc_msgSend)(g[0], sel_registerName([g[1] UTF8String]), [g[2] unsignedIntegerValue]); };
    c[@"rigMethods"] = ^NSString *(NSString *n, NSString *f) { return methods(n, f); };
    c[@"rigTree"] = ^NSString *(JSValue *v) { return ((id (*)(id, SEL))objc_msgSend)(js_to_obj(v), sel_registerName("recursiveDescription")); };
    c[@"rigWatch"] = ^(JSValue *f) { static dispatch_source_t t; static NSString *last; if (t) { dispatch_source_cancel(t); t = nil; } if (!f.isObject) return; last = nil;
        t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue()); dispatch_source_set_timer(t, DISPATCH_TIME_NOW, 5e7, 1e7);
        dispatch_source_set_event_handler(t, ^{ NSString *s = [f callWithArguments:@[]].toString; if (gC.exception) { s = gC.exception.toString; gC.exception = nil; } if (![s isEqual:last]) { last = s; rl_log(@"[WATCH] %@", s); } }); dispatch_resume(t); };
    c[@"rigStats"] = ^NSString *(void) { return [NSString stringWithFormat:@"%d hook calls, %.1f ms", gHookCalls, gHookTime * 1000]; };
    c[@"rigStart"] = ^NSString *(void) { NSString *s = [NSString stringWithContentsOfFile:DIR_ "tweak.js" encoding:NSUTF8StringEncoding error:nil]; gActive = YES;
        NSString *wrapped = [NSString stringWithFormat:@"(function(){%@\n})()", s]; [gC evaluateScript:wrapped withSourceURL:[NSURL URLWithString:@"tweak.js"]]; NSString *e = gC.exception ? [NSString stringWithFormat:@"ERROR %@ line %@", gC.exception, gC.exception[@"line"]] : @"started"; report(@"start"); return e; };
    [c evaluateScript:kPrelude]; report(@"prelude");
}
static void poll(void) {
    NSString *p = DIR_ "cmd.js", *s = [NSString stringWithContentsOfFile:p encoding:NSUTF8StringEncoding error:nil];
    if (s.length) { [NSFileManager.defaultManager removeItemAtPath:p error:nil];
        @autoreleasepool { NSString *r; @try { JSValue *v = [gC evaluateScript:s]; r = gC.exception ? [NSString stringWithFormat:@"ERROR %@", gC.exception] : [v isUndefined] ? @"undefined" : v.toString; gC.exception = nil; } @catch (id e) { r = [NSString stringWithFormat:@"EXCEPTION %@", e]; }
            [r ?: @"nil" writeToFile:DIR_ "out.tmp" atomically:NO encoding:NSUTF8StringEncoding error:nil]; rename("/tmp/sbrig/out.tmp", "/tmp/sbrig/out.txt"); } }
    dispatch_after(dispatch_time(0, 5e7), dispatch_get_main_queue(), ^{ poll(); });
}
static void crashed(NSException *e) { rl_log(@"[CRASH] %@\n%@", e, [e.callStackSymbols componentsJoinedByString:@"\n"]); }
__attribute__((constructor)) static void start(void) {
    if (![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"]) return;
    rl_log(@"[SHIM] in SpringBoard, pid %d", getpid()); NSSetUncaughtExceptionHandler(crashed);
    gPrefs = [@{ @"shown": @4, @"scroll": @"Snap to icon", @"bounce": @YES } mutableCopy];
    dispatch_after(dispatch_time(0, 3e9), dispatch_get_main_queue(), ^{ make_context(); rl_log(@"[SHIM] ready"); poll(); });
}
