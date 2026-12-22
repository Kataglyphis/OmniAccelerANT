// Stands in for the NDK's header; gstreamer_native_test.cpp defines the call.
#pragma once

struct ANativeWindow;

extern "C" void ANativeWindow_release(ANativeWindow *window);
