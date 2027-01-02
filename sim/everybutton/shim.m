// A stand-in for jinsb in the iOS simulator. Loaded into the simulator's own SpringBoard (DYLD_INSERT_LIBRARIES), it
// runs tweak.js there with jinsb's script functions. Test tool only: it cannot be used on an iPhone.
//   /tmp/sbrig/cmd.js -> evaluated in the tweak's context, the answer goes to /tmp/sbrig/out.txt; log: /tmp/sbrig/log.txt
#import <UIKit/UIKit.h>
#import <JavaScriptCore/JavaScriptCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <sys/utsname.h>
#include <dlfcn.h>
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
// Since 2.7.0 the engine notes each call for the case that the phone crashes; here nothing is noted.
typedef struct { int unused; } last_call;
static uint64_t g_inj_sbpid;
static last_call last_call_begin(const char *who, const char *what, int pid) { return (last_call){ 0 }; }
static void last_call_end(last_call *outer) { }
static BOOL last_call_ended(void) { return NO; }
static BOOL inj_target_alive(void) { return YES; }
static NSString *inj_target_bundle(void) { return nil; }
static NSNotificationName const LastCallEnded = @"LastCallEnded";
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
    char rt[8]; method_getReturnType(m, rt, 8); char at[8] = ""; unsigned na = method_getNumberOfArguments(m); if (na == 3) method_getArgumentType(m, 2, at, 8);
    if (*rt == 'v' && na == 2) n = imp_implementationWithBlock(^(id x) { if (!gActive) { ((void (*)(id, SEL))o)(x, s); return; } run_hook(fn, x, @[], ^{ ((void (*)(id, SEL))o)(x, s); }, sn); });
    else if (*rt == 'v' && na == 3 && *at == 'B') n = imp_implementationWithBlock(^(id x, BOOL b) { if (!gActive) { ((void (*)(id, SEL, BOOL))o)(x, s, b); return; } run_hook(fn, x, @[@(b)], ^{ ((void (*)(id, SEL, BOOL))o)(x, s, b); }, sn); });
    else if (*rt == 'v' && na == 3 && *at == '@') n = imp_implementationWithBlock(^(id x, id b) { if (!gActive) { ((void (*)(id, SEL, id))o)(x, s, b); return; } run_hook(fn, x, @[obj_to_js(b, gC)], ^{ ((void (*)(id, SEL, id))o)(x, s, b); }, sn); });
    else if (*rt == 'v' && na == 3 && *at == 'd') n = imp_implementationWithBlock(^(id x, double b) { if (!gActive) { ((void (*)(id, SEL, double))o)(x, s, b); return; } run_hook(fn, x, @[@(b)], ^{ NSArray<JSValue *> *g = [JSContext currentArguments]; ((void (*)(id, SEL, double))o)(x, s, g.count ? g[0].toDouble : b); }, sn); });
    else if (strchr("qQ", *rt) && na == 2) n = imp_implementationWithBlock(^long long(id x) { if (!gActive) return ((long long (*)(id, SEL))o)(x, s); __block long long last = 0; __block BOOL called = NO;
        JSValue *r = run_hook(fn, x, @[], ^double{ called = YES; last = ((long long (*)(id, SEL))o)(x, s); return last; }, sn); if (r && !r.isUndefined) return (long long)r.toDouble; return called ? last : ((long long (*)(id, SEL))o)(x, s); });
    else if (*rt == 'B' && na == 2) n = imp_implementationWithBlock(^BOOL(id x) { if (!gActive) return ((BOOL (*)(id, SEL))o)(x, s); __block BOOL last = NO, called = NO;
        JSValue *r = run_hook(fn, x, @[], ^BOOL{ called = YES; last = ((BOOL (*)(id, SEL))o)(x, s); return last; }, sn); if (r && !r.isUndefined) return r.toBool; return called ? last : ((BOOL (*)(id, SEL))o)(x, s); });
    else if (*rt == '@' && na == 4) n = imp_implementationWithBlock(^id(id x, id b, id d) { if (!gActive) return ((id (*)(id, SEL, id, id))o)(x, s, b, d); __block id last = nil;
        JSValue *r = run_hook(fn, x, @[obj_to_js(b, gC), obj_to_js(d, gC)], ^JSValue *{ last = ((id (*)(id, SEL, id, id))o)(x, s, b, d); return obj_to_js(last, gC); }, sn); return !r || r.isUndefined ? last : js_to_obj(r); });
    else if (*rt == 'B' && na == 4) n = imp_implementationWithBlock(^BOOL(id x, id b, id d) { if (!gActive) return ((BOOL (*)(id, SEL, id, id))o)(x, s, b, d); __block BOOL last = NO;
        JSValue *r = run_hook(fn, x, @[obj_to_js(b, gC), obj_to_js(d, gC)], ^BOOL{ last = ((BOOL (*)(id, SEL, id, id))o)(x, s, b, d); return last; }, sn); return !r || r.isUndefined ? last : r.toBool; });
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
// A press as SpringBoard's own recognizers report it: the simulator has no such buttons.
@interface RigPress : NSObject
@property (nonatomic) NSInteger state; @property (nonatomic, copy) NSString *name;
@end
@implementation RigPress
- (NSMethodSignature *)methodSignatureForSelector:(SEL)s { return [super methodSignatureForSelector:s] ?: [NSMethodSignature signatureWithObjCTypes:"q@:"]; }
- (void)forwardInvocation:(NSInvocation *)i { rl_log(@"[PRESS] asked for %@", NSStringFromSelector(i.selector)); long long z = 0; if (i.methodSignature.methodReturnLength == 8) [i setReturnValue:&z]; }
@end
static NSMutableDictionary *gTargets; static NSMutableArray *gIOS;
static id target(NSString *cn) {       // SpringBoard's own button; where the simulator has none, an empty one of the same class
    if (!gTargets) gTargets = [NSMutableDictionary dictionary]; if (gTargets[cn]) return gTargets[cn];
    NSString *p = @{ @"SBCaptureHardwareButton": @"captureHardwareButton", @"SBActionHardwareButton": @"actionHardwareButton", @"SBLockHardwareButton": @"lockHardwareButton", @"SBVolumeHardwareButton": @"volumeHardwareButton", @"SBCombinationHardwareButtonActions": @"" }[cn]; id app = UIApplication.sharedApplication, t = nil;
    if (p.length && [app respondsToSelector:NSSelectorFromString(p)]) t = ((id (*)(id, SEL))objc_msgSend)(app, NSSelectorFromString(p));
    Class k = objc_getClass(cn.UTF8String); rl_log(@"[RIG] %@: %@", cn, t ? @"SpringBoard's own" : k ? @"none here, an empty one" : @"no such class"); if (!t && k) t = class_createInstance(k, 0); if (t) gTargets[cn] = t; return t;
}
static void make_context(void) {
    JSContext *c = gC = [JSContext new]; gPF = [NSMutableArray array]; gSW = [NSMutableArray array]; gGone = [NSMutableArray array]; gKeep = [NSMutableArray array];
    c.exceptionHandler = ^(JSContext *cc, JSValue *e) { cc.exception = e; };
    c[@"__log"] = ^(NSString *l) { rl_log(@"[JS] %@", l); };
    c[@"__send"] = ^JSValue *(JSValue *t, NSString *n, JSValue *a) { return send([JSContext currentContext], t, n, a); };
    c[@"__cls"] = ^JSValue *(NSString *n) { return obj_to_js((id)objc_getClass(n.UTF8String), gC); };
    c[@"__hook"] = ^BOOL(NSString *a, NSString *b, JSValue *f) { return hook(a, b, f); };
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
    gIOS = [NSMutableArray array];
    c[@"rigHas"] = ^NSString *(NSString *cn, NSString *sn) { Class k = objc_getClass(cn.UTF8String); if (!k) return @"no class"; SEL s = sel_registerName(sn.UTF8String); return class_getInstanceMethod(k, s) ? @"yes" : class_getClassMethod(k, s) ? @"class" : @"no method"; };
    c[@"rigEncoding"] = ^NSString *(NSString *cn, NSString *sn) { Method m = class_getInstanceMethod(objc_getClass(cn.UTF8String), sel_registerName(sn.UTF8String)); return m ? @(method_getTypeEncoding(m)) : @"none"; };
    c[@"rigIvar"] = ^BOOL(NSString *cn, NSString *n) { Class k = objc_getClass(cn.UTF8String); return k && class_getInstanceVariable(k, n.UTF8String); };
    c[@"rigRecord"] = ^NSString *(NSString *cn, NSString *sn) {      // what iOS would get is written down instead of carried out
        Class k = objc_getClass(cn.UTF8String); SEL s = sel_registerName(sn.UTF8String); Method m = k ? class_getInstanceMethod(k, s) : NULL; if (!m) return @"missing"; BOOL one = method_getNumberOfArguments(m) == 3;
        IMP n = one ? imp_implementationWithBlock(^(id x, id r) { [gIOS addObject:[NSString stringWithFormat:@"%@%ld", sn, [r isKindOfClass:RigPress.class] ? (long)[r state] : 0L]]; }) : imp_implementationWithBlock(^(id x) { [gIOS addObject:sn]; });
        class_replaceMethod(k, s, n, method_getTypeEncoding(m)); return @"recording"; };
    c[@"rigIOS"] = ^NSString *{ NSString *s = [gIOS componentsJoinedByString:@" "]; [gIOS removeAllObjects]; return s; };
    c[@"rigPress"] = ^(NSString *cn, NSString *sn, int state, NSString *name) { id t = target(cn); if (!t) return; SEL s = sel_registerName(sn.UTF8String); if (![sn hasSuffix:@":"]) { ((void (*)(id, SEL))objc_msgSend)(t, s); return; }
        RigPress *r = [RigPress new]; r.state = state; r.name = name.length ? name : nil; ((void (*)(id, SEL, id))objc_msgSend)(t, s, r); };
    c[@"rigMethods"] = ^NSString *(NSString *n, NSString *f) { return methods(n, f); };
    c[@"rigTree"] = ^NSString *(JSValue *v) { return ((id (*)(id, SEL))objc_msgSend)(js_to_obj(v), sel_registerName("recursiveDescription")); };
    c[@"rigShot"] = ^NSString *(NSString *name) { UIImage *(*f)(void) = dlsym(RTLD_DEFAULT, "_UICreateScreenUIImage"); UIImage *i = f ? f() : nil; if (!i) return @"no picture"; [UIImagePNGRepresentation(i) writeToFile:[NSString stringWithFormat:DIR_ "shots/%@.png", name] atomically:NO]; return @"saved"; };
    c[@"rigStats"] = ^NSString *(void) { return [NSString stringWithFormat:@"%d hook calls, %.1f ms", gHookCalls, gHookTime * 1000]; };
    c[@"rigStart"] = ^NSString *(void) { NSString *s = [NSString stringWithContentsOfFile:DIR_ "tweak.js" encoding:NSUTF8StringEncoding error:nil]; gActive = YES;
        NSString *wrapped = [NSString stringWithFormat:@"(function(){%@\n})()", s]; [gC evaluateScript:wrapped withSourceURL:[NSURL URLWithString:@"tweak.js"]]; NSString *e = gC.exception ? [NSString stringWithFormat:@"ERROR %@ line %@", gC.exception, gC.exception[@"line"]] : @"started"; report(@"start"); return e; };
    [c evaluateScript:kPrelude]; report(@"prelude");
}
static void poll(void) {
    static double last; double t = CACurrentMediaTime(); if (last && t - last > 2) rl_log(@"[SHIM] SpringBoard stood still for %.1f s", t - last); last = t;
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
    NSData *pj = [NSData dataWithContentsOfFile:DIR_ "package.json"]; NSDictionary *pk = pj ? [NSJSONSerialization JSONObjectWithData:pj options:0 error:nil] : nil;
    for (NSDictionary *r in pk[@"prefs"]) if (r[@"key"] && r[@"default"]) gPrefs[r[@"key"]] = r[@"default"];
    dispatch_after(dispatch_time(0, 3e9), dispatch_get_main_queue(), ^{ make_context(); rl_log(@"[SHIM] ready"); poll(); });
}
