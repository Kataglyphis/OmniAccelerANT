#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "ort_device.h"
#include "utils.h"

#ifdef OMNI_WINDOWS_ORT_MARKER
#if !defined(_M_X64) && !defined(__x86_64__)
#error "Windows GPU builds require an x64 target"
#endif

#endif

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
#ifdef OMNI_WINDOWS_ORT_MARKER
  ::OutputDebugStringA(OMNI_WINDOWS_ORT_MARKER);
#endif
#ifdef OMNI_WINDOWS_ORT_DEVICE
  if (!ConfigureOrtDevice(OMNI_WINDOWS_ORT_DEVICE)) {
    ::MessageBoxW(nullptr, L"Invalid or unavailable KATAGLYPHIS_ORT_DEVICE for this package.",
                  L"OmniAccelerANT", MB_OK | MB_ICONERROR);
    return EXIT_FAILURE;
  }
#endif
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"omni_accelerant", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
