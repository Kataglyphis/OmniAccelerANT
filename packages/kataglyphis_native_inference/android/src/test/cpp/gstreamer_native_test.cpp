// The plugin's Android pipeline code on Linux: real GStreamer, stand-ins for Android's window, log and JNI strings.

#include "../../main/cpp/gstreamer_native.cpp"

#include <cstdarg>
#include <cstdio>
#include <set>

struct ANativeWindow
{
};

namespace {
std::set<ANativeWindow *> g_held_windows;
bool g_surface_gives_window = true;
int g_failures = 0;

void check(bool holds, const char *what)
{
    if (holds) return;
    ++g_failures;
    std::printf("FAIL %s\n", what);
}
}// namespace

extern "C" ANativeWindow *ANativeWindow_fromSurface(JNIEnv * /*env*/, jobject /*surface*/)
{
    if (!g_surface_gives_window) return nullptr;
    return *g_held_windows.insert(new ANativeWindow).first;
}

extern "C" void ANativeWindow_release(ANativeWindow *window)
{
    check(g_held_windows.erase(window) == 1, "a window is released once, and only while it is held");
    delete window;
}

extern "C" int __android_log_print(int /*priority*/, const char *tag, const char *format, ...)
{
    std::va_list arguments;
    va_start(arguments, format);
    std::printf("%s: ", tag);
    const int written = std::vprintf(format, arguments);
    std::printf("\n");
    va_end(arguments);
    return written;
}

// The host's GStreamer finds its plugins by itself; the app links them in and registers them.
extern "C" {
void gst_plugin_coreelements_register(void) {}
void gst_plugin_app_register(void) {}
void gst_plugin_videotestsrc_register(void) {}
void gst_plugin_opengl_register(void) {}
}

namespace {
/// The JNI string calls the plugin makes; a jstring here points at a std::string.
class FakeEnv
{
  public:
    FakeEnv()
    {
        functions_.GetStringUTFChars = [](JNIEnv *, jstring text, jboolean *) {
            return reinterpret_cast<std::string *>(text)->c_str();
        };
        functions_.ReleaseStringUTFChars = [](JNIEnv *, jstring, const char *) {};
        env_.functions = &functions_;
    }

    JNIEnv *get() { return &env_; }

  private:
    JNINativeInterface_ functions_{};
    JNIEnv env_{};
};

FakeEnv g_env;
int g_surface = 0;

bool create()
{
    return Java_com_example_kataglyphis_1native_1inference_GStreamerNative_create(
      g_env.get(), nullptr, reinterpret_cast<jobject>(&g_surface));
}

bool set_pipeline(std::string description)
{
    return Java_com_example_kataglyphis_1native_1inference_GStreamerNative_setPipeline(
      g_env.get(), nullptr, reinterpret_cast<jstring>(&description));
}

bool play() { return Java_com_example_kataglyphis_1native_1inference_GStreamerNative_play(g_env.get(), nullptr); }

void dispose() { Java_com_example_kataglyphis_1native_1inference_GStreamerNative_dispose(g_env.get(), nullptr); }

/// The page creates its texture again when it retries a failed start.
void a_new_texture_gives_the_old_window_back()
{
    check(create() && g_held_windows.size() == 1, "a texture holds one window");
    check(set_pipeline("videotestsrc ! appsink") && play(), "the test pattern plays");
    check(create() && g_held_windows.size() == 1, "a second texture gives the first one's window back");
    check(!play(), "the pipeline of the first texture is gone with its window");

    g_surface_gives_window = false;
    check(!create() && g_held_windows.empty(), "a surface without a window leaves none behind");
    g_surface_gives_window = true;

    check(create(), "the next texture works");
    dispose();
    check(g_held_windows.empty(), "dispose gives the window back");
}
}// namespace

int main()
{
    a_new_texture_gives_the_old_window_back();
    std::printf(
      g_failures == 0 ? "Android pipeline checks passed\n" : "%d Android pipeline check(s) failed\n", g_failures);
    return g_failures == 0 ? 0 : 1;
}
