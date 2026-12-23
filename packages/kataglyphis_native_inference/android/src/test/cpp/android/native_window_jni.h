// Stands in for the NDK's header; gstreamer_native_test.cpp defines the call.
#pragma once

#include <android/native_window.h>
#include <jni.h>

extern "C" ANativeWindow *ANativeWindow_fromSurface(JNIEnv *env, jobject surface);
