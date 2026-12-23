// The plugin's Android pipeline code on Linux: real GStreamer, stand-ins for Android's window, log and JNI strings.

#include "../../main/cpp/gstreamer_native.cpp"

#include <chrono>
#include <cstdarg>
#include <cstdio>
#include <functional>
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
        functions_.NewStringUTF = [](JNIEnv *, const char *text) {
            static std::string answer;
            answer = text;
            return reinterpret_cast<jstring>(&answer);
        };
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

int supersede()
{ return Java_com_example_kataglyphis_1native_1inference_GStreamerNative_supersede(g_env.get(), nullptr); }

bool set_pipeline(std::string description, int command)
{
    return Java_com_example_kataglyphis_1native_1inference_GStreamerNative_setPipeline(
      g_env.get(), nullptr, reinterpret_cast<jstring>(&description), command);
}

bool set_pipeline(std::string description) { return set_pipeline(std::move(description), supersede()); }

bool play(int command)
{ return Java_com_example_kataglyphis_1native_1inference_GStreamerNative_play(g_env.get(), nullptr, command); }

bool play() { return play(supersede()); }

/// Empty while the pipeline gives pictures.
std::string failure(int silent_ms)
{
    jstring reason =
      Java_com_example_kataglyphis_1native_1inference_GStreamerNative_failure(g_env.get(), nullptr, silent_ms);
    return reason ? *reinterpret_cast<std::string *>(reason) : std::string();
}

void wait_ms(int milliseconds) { std::this_thread::sleep_for(std::chrono::milliseconds(milliseconds)); }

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

/// What a page that says "Playing" learns of its pipeline half a second later.
std::string half_a_second_of(const char *pipeline)
{
    check(create() && set_pipeline(pipeline) && play(), pipeline);
    wait_ms(500);
    const std::string reason = failure(300);
    dispose();
    return reason;
}

void a_pipeline_that_stops_says_why()
{
    check(half_a_second_of("videotestsrc is-live=true ! appsink max-buffers=1 drop=true").empty(), "pictures come");
    check(half_a_second_of("videotestsrc is-live=true ! identity error-after=3 ! appsink").find("bus error: ") == 0,
      "an element's error is told");
    check(half_a_second_of("videotestsrc num-buffers=3 ! appsink wait-on-eos=false") == "the source ended",
      "the end is told");
    check(half_a_second_of("appsrc is-live=true ! appsink async=false").find("no frame for ") == 0,
      "a silent camera is told");
    check(!failure(300).empty(), "without a pipeline nothing plays");
}

/// How long a closing page waits for [slow], which runs on the command thread.
std::chrono::steady_clock::duration time_to_close_during(const std::function<bool(int)> &slow)
{
    const int command = supersede();
    bool succeeded = true;
    std::thread running([&] { succeeded = slow(command); });
    wait_ms(300);
    const auto closing = std::chrono::steady_clock::now();
    supersede();
    dispose();
    const auto waited = std::chrono::steady_clock::now() - closing;
    running.join();
    check(!succeeded, "a replaced command fails");
    return waited;
}

/// A camera that never answers holds its start for 15 s; Android kills an app whose platform thread waits that long.
void a_newer_command_ends_a_slow_start()
{
    const auto at_once = std::chrono::seconds(2);
    check(create(), "a texture for the slow start");
    check(time_to_close_during([](int command) { return set_pipeline("appsrc ! appsink", command); }) < at_once,
      "the closing page does not wait for a source without a frame");

    check(create() && set_pipeline("appsrc is-live=true ! appsink"), "a live source is ready before its first frame");
    check(time_to_close_during([](int command) { return play(command); }) < at_once,
      "the closing page does not wait for a live source either");

    check(create(), "a texture after them");
    const int older = supersede();
    supersede();
    check(!set_pipeline("videotestsrc ! appsink", older), "a command replaced before its turn starts nothing");
    dispose();
}
}// namespace

int main()
{
    a_new_texture_gives_the_old_window_back();
    a_pipeline_that_stops_says_why();
    a_newer_command_ends_a_slow_start();
    std::printf(
      g_failures == 0 ? "Android pipeline checks passed\n" : "%d Android pipeline check(s) failed\n", g_failures);
    return g_failures == 0 ? 0 : 1;
}
