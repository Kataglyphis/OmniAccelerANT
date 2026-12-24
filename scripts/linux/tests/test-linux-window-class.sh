#!/usr/bin/env bash
# The real linux/ window code on a stand-in Flutter view under Xvfb: its class and title against the menu entry; not covered: Wayland, GNOME's header bar, a real dock.
set -uo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
# The push hook runs on hosts without GTK's headers; in CI and in the image a missing one fails below.
if [ -z "${CI:-}${KATAGLYPHIS_IN_CONTAINER:-}" ] && ! pkg-config --exists gtk+-3.0 2>/dev/null; then
  echo "  SKIP [test-linux-window-class.sh] this host lacks GTK 3's headers"
  exit 77
fi
t_workdir
entry="${repo}/linux/packaging/omni-accelerant.desktop"

mkdir -p "${work}/include/flutter_linux" "${work}/include/flutter"
cat > "${work}/include/flutter_linux/flutter_linux.h" <<'STUB'
#pragma once
#include <gtk/gtk.h>
typedef struct _FlDartProject FlDartProject;
typedef GtkWidget FlView;
static void fl_stub_free(FlDartProject* project) { g_free(project); }
G_DEFINE_AUTOPTR_CLEANUP_FUNC(FlDartProject, fl_stub_free)
static FlDartProject* fl_dart_project_new() { return reinterpret_cast<FlDartProject*>(g_malloc0(1)); }
static void fl_dart_project_set_dart_entrypoint_arguments(FlDartProject*, char**) {}
static FlView* fl_view_new(FlDartProject*) { return gtk_label_new("view"); }
#define FL_PLUGIN_REGISTRY(view) (view)
STUB
printf '#pragma once\nstatic void fl_register_plugins(GtkWidget*) {}\n' > "${work}/include/flutter/generated_plugin_registrant.h"

cat > "${work}/window.py" <<'PY'
"""Prints "<instance>|<class>|<title>" of the first window that has a class; waits up to 20 s for it."""
import ctypes
import time

x11 = ctypes.CDLL("libX11.so.6")
Window = ctypes.c_ulong


class ClassHint(ctypes.Structure):
    _fields_ = [("name", ctypes.c_char_p), ("cls", ctypes.c_char_p)]


x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultRootWindow.restype = Window
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XQueryTree.argtypes = [ctypes.c_void_p, Window] + [ctypes.c_void_p] * 4
x11.XGetClassHint.argtypes = [ctypes.c_void_p, Window, ctypes.c_void_p]
x11.XFetchName.argtypes = [ctypes.c_void_p, Window, ctypes.c_void_p]
x11.XGetWindowAttributes.argtypes = [ctypes.c_void_p, Window, ctypes.c_void_p]
handler = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)(lambda *_: 0)
x11.XSetErrorHandler(handler)
display = x11.XOpenDisplay(None)
deadline = time.monotonic() + 20
while display and time.monotonic() < deadline:
    root, parent, children, count = Window(), Window(), ctypes.POINTER(Window)(), ctypes.c_uint()
    x11.XQueryTree(display, x11.XDefaultRootWindow(display), *(ctypes.byref(v) for v in (root, parent, children, count)))
    for window in children[: count.value]:
        hint, title = ClassHint(), ctypes.c_char_p()
        if x11.XGetClassHint(display, window, ctypes.byref(hint)) and x11.XFetchName(display, window, ctypes.byref(title)):
            # GTK's own leader window is named after the program and never shown.
            if title.value != hint.name:
                print(f"{hint.name.decode()}|{hint.cls.decode()}|{title.value.decode()}")
                raise SystemExit(0)
    time.sleep(0.2)
raise SystemExit("no window with a class and a title")
PY

t_case "the window code builds as linux/CMakeLists.txt defines its application id"
app_id="$(sed -n 's/^set(APPLICATION_ID "\(.*\)")\r*$/\1/p' "${repo}/linux/CMakeLists.txt")"
t_assert_eq org.kataglyphis.omniaccelerant "${app_id}" "it names the settings folder, so it never changes"
gtk_flags="$(pkg-config --cflags --libs gtk+-3.0)"
# Copies, because an include in quotes looks beside the source first and would find Flutter's own registrant.
cp "${repo}/linux/main.cc" "${repo}/linux/my_application.cc" "${repo}/linux/my_application.h" "${work}/"
# shellcheck disable=SC2086 # pkg-config prints separate flags.
built="$(g++ -std=c++17 "-DAPPLICATION_ID=\"${app_id}\"" -I"${work}/include" \
  "${work}/main.cc" "${work}/my_application.cc" -o "${work}/omni_accelerant" ${gtk_flags} 2>&1)"
t_assert_eq 0 "$?" "${built}"

t_case "the window's class is the menu entry's StartupWMClass, and its title the app's name"
seen="$(NO_AT_BRIDGE=1 GDK_BACKEND=x11 xvfb-run -a bash -c '"$1" >/dev/null 2>&1 & app=$!; python3 -I "$2"; kill "$app"' _ \
  "${work}/omni_accelerant" "${work}/window.py" 2>&1)"
IFS='|' read -r instance class title <<< "${seen}"
t_assert_eq "$(sed -n 's/^StartupWMClass=//p' "${entry}")" "${instance}" "${seen}"
t_assert_eq "${instance^}" "${class}" "GTK's own spelling of the same class"
t_assert_eq "$(sed -n 's/^Name=//p' "${entry}")" "${title}"

t_summary
