// Keeps an engine that only takes pictures behind everything else: no Dock
// icon, no focus, its window at the back. scripts/quiet builds it and
// scripts/engine inserts it when QUIET is set. The game itself never contains it.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>

static BOOL (*policy)(id, SEL, NSApplicationActivationPolicy);
static BOOL accessory(id app, SEL call, NSApplicationActivationPolicy wanted) {
  return policy(app, call, NSApplicationActivationPolicyAccessory);
}
static void stay(id app, SEL call) {}
static void stayFlag(id app, SEL call, BOOL force) {}
static BOOL stayOptions(id app, SEL call, NSUInteger options) { return YES; }
static void back(id window, SEL call, id sender) { [(NSWindow *)window orderBack:sender]; }

static void replace(Class kind, SEL call, IMP with) {
  Method method = class_getInstanceMethod(kind, call);
  if (method) method_setImplementation(method, with);
}

__attribute__((constructor)) static void quiet(void) {
  Method method = class_getInstanceMethod([NSApplication class], @selector(setActivationPolicy:));
  policy = (void *)method_getImplementation(method);
  method_setImplementation(method, (IMP)accessory);
  replace([NSApplication class], @selector(activateIgnoringOtherApps:), (IMP)stayFlag);
  replace([NSApplication class], NSSelectorFromString(@"activate"), (IMP)stay);
  replace([NSRunningApplication class], @selector(activateWithOptions:), (IMP)stayOptions);
  replace([NSWindow class], @selector(makeKeyAndOrderFront:), (IMP)back);
  replace([NSWindow class], @selector(orderFront:), (IMP)back);
}
