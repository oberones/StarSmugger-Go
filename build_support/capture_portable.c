#include "gdextension_interface.h"
#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>

// The Godot window starts unfocusable. Also keep unattended captures below
// other applications on Windows, where a covered window continues drawing.
static BOOL CALLBACK lower_game_window(HWND window, LPARAM unused) {
    DWORD owner = 0;
    GetWindowThreadProcessId(window, &owner);
    if (owner == GetCurrentProcessId() && IsWindowVisible(window)) {
        SetWindowPos(window, HWND_BOTTOM, 0, 0, 0, 0,
            SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
    }
    return TRUE;
}
static void initialize(void *data, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
    int count = 0;
    LPWSTR *args = CommandLineToArgvW(GetCommandLineW(), &count);
    if (!args) return;
    for (int i = 1; i < count; ++i) {
        if (lstrcmpW(args[i], L"--screenshot") == 0 || lstrcmpW(args[i], L"--self-test") == 0) {
            EnumWindows(lower_game_window, 0);
            break;
        }
    }
    LocalFree(args);
}
#define CAPTURE_EXPORT __declspec(dllexport)
#else
// Linux honors Godot's initial no_focus window flag directly.
static void initialize(void *data, GDExtensionInitializationLevel level) {}
#define CAPTURE_EXPORT __attribute__((visibility("default")))
#endif
static void terminate(void *data, GDExtensionInitializationLevel level) {}
CAPTURE_EXPORT GDExtensionBool capture_focus_init(GDExtensionInterfaceGetProcAddress api,
        GDExtensionClassLibraryPtr library, GDExtensionInitialization *configuration) {
    configuration->minimum_initialization_level = GDEXTENSION_INITIALIZATION_CORE;
    configuration->initialize = initialize;
    configuration->deinitialize = terminate;
    configuration->userdata = NULL;
    return 1;
}
