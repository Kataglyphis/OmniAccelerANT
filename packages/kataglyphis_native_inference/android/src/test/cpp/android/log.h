// Stands in for the NDK's header; gstreamer_native_test.cpp defines the call.
#pragma once

enum { ANDROID_LOG_INFO = 4, ANDROID_LOG_WARN = 5, ANDROID_LOG_ERROR = 6 };

extern "C" int __android_log_print(int priority, const char *tag, const char *format, ...);
