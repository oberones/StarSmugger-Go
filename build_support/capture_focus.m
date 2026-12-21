#import <AppKit/AppKit.h>
#import <objc/runtime.h>
#include "gdextension_interface.h"

// The macOS display driver activates the app even when the window has no_focus.
// Omit that request for automated runs before Godot creates the first window.
static void keep_current_app_active(id self, SEL command) {}
static void initialize(void *data, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_CORE) return;
    NSArray *arguments = NSProcessInfo.processInfo.arguments;
    if (![arguments containsObject:@"--screenshot"] && ![arguments containsObject:@"--self-test"]) return;
    Class application = NSClassFromString(@"GodotApplication");
    Method method = class_getInstanceMethod(application, NSSelectorFromString(@"activateApplication"));
    if (method) method_setImplementation(method, (IMP)keep_current_app_active);
}
static void terminate(void *data, GDExtensionInitializationLevel level) {}
GDExtensionBool capture_focus_init(GDExtensionInterfaceGetProcAddress api,
        GDExtensionClassLibraryPtr library, GDExtensionInitialization *configuration) {
    configuration->minimum_initialization_level = GDEXTENSION_INITIALIZATION_CORE;
    configuration->initialize = initialize;
    configuration->deinitialize = terminate;
    configuration->userdata = NULL;
    return 1;
}
