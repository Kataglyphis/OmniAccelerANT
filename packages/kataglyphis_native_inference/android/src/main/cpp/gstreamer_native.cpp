#include <android/log.h>
#include <android/native_window.h>
#include <android/native_window_jni.h>
#include <jni.h>

#include <gst/app/gstappsink.h>
#include <gst/gst.h>
#include <gst/video/video.h>
#include <gst/video/videooverlay.h>

#include <glib.h>

#include <atomic>
#include <thread>

// Undeclared in the SDK's headers; androidmedia needs the JavaVM set before it registers.
extern "C" {
#ifdef GST_ANDROIDMEDIA_AVAILABLE
void gst_amc_jni_set_java_vm(JavaVM *java_vm);
void gst_amc_jni_initialize(void);
#endif
}

// C linkage, to match the static plugin archives' register symbols.
extern "C" {
GST_PLUGIN_STATIC_DECLARE(coreelements);// Contains videoconvert, videoscale, appsink, appsrc
GST_PLUGIN_STATIC_DECLARE(app);
GST_PLUGIN_STATIC_DECLARE(videotestsrc);
#ifdef GST_AUTODETECT_AVAILABLE
GST_PLUGIN_STATIC_DECLARE(autodetect);
#endif
#ifdef GST_ANDROIDMEDIA_AVAILABLE
GST_PLUGIN_STATIC_DECLARE(androidmedia);// Android media plugin (Camera1) - if available
#endif
#ifdef GST_VIDEOCONVERT_AVAILABLE
// Many GStreamer Android SDKs ship videoconvert/videoscale in the combined plugin "videoconvertscale".
GST_PLUGIN_STATIC_DECLARE(videoconvertscale);
#endif
#ifdef GST_AHC_AVAILABLE
GST_PLUGIN_STATIC_DECLARE(ahc);// Android Camera NDK (Camera2) - modern camera source
// Some SDKs ship the Camera2 source as plugin "ndk"; without registering it ahcsrc is missing at runtime.
GST_PLUGIN_STATIC_DECLARE(ndk);
#endif
GST_PLUGIN_STATIC_DECLARE(opengl);
}

#include <mutex>
#include <string>

namespace {
constexpr const char *kTag = "KataglyphisGStreamer";
constexpr const char *kReplaced = "A newer command replaced this one";

#ifdef GST_ANDROIDMEDIA_AVAILABLE
constexpr const char *kFlagAndroidMedia = "1";
#else
constexpr const char *kFlagAndroidMedia = "0";
#endif

#ifdef GST_AHC_AVAILABLE
constexpr const char *kFlagAhc = "1";
#else
constexpr const char *kFlagAhc = "0";
#endif

// Track if the JNI VM has been set for GStreamer Android media plugins.
bool g_jni_vm_set = false;

struct GstContextState
{
    GstElement *pipeline = nullptr;
    ANativeWindow *window = nullptr;
    bool initialized = false;

    // Some camera sources need a running GLib main loop: one per process, never stopped.
    GMainContext *main_context = nullptr;
    GMainLoop *main_loop = nullptr;
    bool main_loop_started = false;
};

std::mutex g_mutex;
GstContextState g_state;
std::string g_last_error;

// The newest command's number. An older one stops waiting for its state, so nobody waits 15 s for g_mutex.
std::atomic<int> g_newest_command{ 0 };

bool replaced(int command) { return command != g_newest_command; }

// When the source gave its last buffer. A camera another app takes only falls silent: ahcsrc posts no error for it.
std::atomic<gint64> g_last_buffer_us{ 0 };

void setLastError(const std::string &msg)
{
    g_last_error = msg;
    __android_log_print(ANDROID_LOG_ERROR, kTag, "%s", msg.c_str());
}

void appendLastError(const std::string &msg)
{
    if (!g_last_error.empty()) g_last_error += "\n";
    g_last_error += msg;
    __android_log_print(ANDROID_LOG_ERROR, kTag, "%s", msg.c_str());
}

void logError(const char *msg) { __android_log_print(ANDROID_LOG_ERROR, kTag, "%s", msg); }

void logInfo(const char *msg) { __android_log_print(ANDROID_LOG_INFO, kTag, "%s", msg); }

const char *stateToStr(GstState state)
{
    switch (state) {
    case GST_STATE_VOID_PENDING:
        return "VOID_PENDING";
    case GST_STATE_NULL:
        return "NULL";
    case GST_STATE_READY:
        return "READY";
    case GST_STATE_PAUSED:
        return "PAUSED";
    case GST_STATE_PLAYING:
        return "PLAYING";
    default:
        return "UNKNOWN";
    }
}

using ParseMessage = void (*)(GstMessage *, GError **, gchar **);

std::string messageText(GstMessage *msg, const char *kind, ParseMessage parse)
{
    GError *err = nullptr;
    gchar *dbg = nullptr;
    parse(msg, &err, &dbg);
    const std::string line =
      std::string("bus ") + kind + ": " + (err ? err->message : "unknown") + " (" + (dbg ? dbg : "no debug") + ")";
    if (err) g_error_free(err);
    g_free(dbg);
    return line;
}

void logBusMessagesWithWait(GstBus *bus, guint64 timeoutNanos)
{
    if (!bus) return;
    const GstMessageType mask = static_cast<GstMessageType>(
      GST_MESSAGE_ERROR | GST_MESSAGE_WARNING | GST_MESSAGE_INFO | GST_MESSAGE_ASYNC_DONE | GST_MESSAGE_STATE_CHANGED);

    while (GstMessage *msg = gst_bus_timed_pop_filtered(bus, timeoutNanos, mask)) {
        switch (GST_MESSAGE_TYPE(msg)) {
        case GST_MESSAGE_ERROR:
            appendLastError(messageText(msg, "error", gst_message_parse_error));
            break;
        case GST_MESSAGE_WARNING:
            appendLastError(messageText(msg, "warning", gst_message_parse_warning));
            break;
        case GST_MESSAGE_INFO:
            logInfo(messageText(msg, "info", gst_message_parse_info).c_str());
            break;
        case GST_MESSAGE_ASYNC_DONE:
            logInfo("bus async-done");
            break;
        case GST_MESSAGE_STATE_CHANGED: {
            GstState oldState, newState, pending;
            gst_message_parse_state_changed(msg, &oldState, &newState, &pending);
            __android_log_print(ANDROID_LOG_INFO,
              kTag,
              "bus state-changed: %s -> %s (pending %s)",
              stateToStr(oldState),
              stateToStr(newState),
              stateToStr(pending));
            break;
        }
        default:
            break;
        }
        gst_message_unref(msg);
    }
}

GstPadProbeReturn note_buffer(GstPad * /*pad*/, GstPadProbeInfo * /*info*/, gpointer /*data*/)
{
    g_last_buffer_us = g_get_monotonic_time();
    return GST_PAD_PROBE_OK;
}

void watch_source(GstElement *pipeline)
{
    GstIterator *sources = gst_bin_iterate_sources(GST_BIN(pipeline));
    GValue item = G_VALUE_INIT;
    if (gst_iterator_next(sources, &item) == GST_ITERATOR_OK) {
        GstPad *pad = gst_element_get_static_pad(GST_ELEMENT(g_value_get_object(&item)), "src");
        if (pad) {
            const auto buffers =
              static_cast<GstPadProbeType>(GST_PAD_PROBE_TYPE_BUFFER | GST_PAD_PROBE_TYPE_BUFFER_LIST);
            gst_pad_add_probe(pad, buffers, note_buffer, nullptr, nullptr);
            gst_object_unref(pad);
        }
        g_value_unset(&item);
    }
    gst_iterator_free(sources);
}
const char *stateChangeReturnToStr(GstStateChangeReturn ret)
{
    switch (ret) {
    case GST_STATE_CHANGE_FAILURE:
        return "FAILURE";
    case GST_STATE_CHANGE_SUCCESS:
        return "SUCCESS";
    case GST_STATE_CHANGE_ASYNC:
        return "ASYNC";
    case GST_STATE_CHANGE_NO_PREROLL:
        return "NO_PREROLL";
    default:
        return "UNKNOWN";
    }
}

void ensure_gst_init_unlocked()
{
    if (g_state.initialized) return;
    int argc = 0;
    char **argv = nullptr;
    gst_init(&argc, &argv);

    __android_log_print(ANDROID_LOG_INFO, kTag, "Compile flags: androidmedia=%s ahc=%s", kFlagAndroidMedia, kFlagAhc);

    // Camera1/Camera2 sources post callbacks and state changes through this loop.
    if (!g_state.main_loop_started) {
        g_state.main_context = g_main_context_new();
        g_state.main_loop = g_main_loop_new(g_state.main_context, FALSE);
        GMainContext *ctx = g_state.main_context;
        GMainLoop *loop = g_state.main_loop;
        std::thread([ctx, loop]() {
            g_main_context_push_thread_default(ctx);
            g_main_loop_run(loop);
            g_main_context_pop_thread_default(ctx);
        }).detach();
        g_state.main_loop_started = true;
        logInfo("Started GLib main loop thread");
    }

#ifdef GST_ANDROIDMEDIA_AVAILABLE
    // Before registering androidmedia, so its Java classes load; needs init()'s gst_amc_jni_set_java_vm() first.
    if (g_jni_vm_set) {
        gst_amc_jni_initialize();
        __android_log_print(ANDROID_LOG_INFO, kTag, "gst_amc_jni_initialize called");
    } else {
        __android_log_print(
          ANDROID_LOG_WARN, kTag, "JavaVM not set - androidmedia plugin may not work. Call init() first!");
    }
#endif

    // Register all necessary plugins
    GST_PLUGIN_STATIC_REGISTER(coreelements);// videoconvert, appsink, appsrc, videoscale
    GST_PLUGIN_STATIC_REGISTER(app);// app elements
    GST_PLUGIN_STATIC_REGISTER(videotestsrc);// test patterns
#ifdef GST_AUTODETECT_AVAILABLE
    {
        gst_plugin_autodetect_register();
        GstPlugin *plugin = gst_registry_find_plugin(gst_registry_get(), "autodetect");
        __android_log_print(ANDROID_LOG_INFO, kTag, "Static register autodetect: %s", plugin ? "ok" : "fail");
        if (plugin) gst_object_unref(plugin);
    }
#endif
#ifdef GST_ANDROIDMEDIA_AVAILABLE
    {
        gst_plugin_androidmedia_register();
        GstPlugin *plugin = gst_registry_find_plugin(gst_registry_get(), "androidmedia");
        __android_log_print(ANDROID_LOG_INFO, kTag, "Static register androidmedia: %s", plugin ? "ok" : "fail");
        if (plugin) gst_object_unref(plugin);

        // Check if camera elements are now available
        GstElementFactory *ahcsrc_factory = gst_element_factory_find("ahcsrc");
        GstElementFactory *ahc2src_factory = gst_element_factory_find("ahc2src");
        __android_log_print(ANDROID_LOG_INFO,
          kTag,
          "Camera elements: ahcsrc=%s ahc2src=%s",
          ahcsrc_factory ? "yes" : "no",
          ahc2src_factory ? "yes" : "no");
        if (ahcsrc_factory) gst_object_unref(ahcsrc_factory);
        if (ahc2src_factory) gst_object_unref(ahc2src_factory);
    }
#endif
#ifdef GST_VIDEOCONVERT_AVAILABLE
    // Video format conversion + scaling (combined plugin in many Android SDK builds).
    GST_PLUGIN_STATIC_REGISTER(videoconvertscale);
#endif
#ifdef GST_AHC_AVAILABLE
    GST_PLUGIN_STATIC_REGISTER(ahc);// Android Camera2 NDK (modern, preferred for Pixel 4+)
    GST_PLUGIN_STATIC_REGISTER(ndk);// Android Camera2 NDK (alternate plugin name)
#endif
    GST_PLUGIN_STATIC_REGISTER(opengl);// glimagesink, etc

    // Log available elements for debugging
    GstRegistry *registry = gst_registry_get();
    GList *plugins = gst_registry_get_plugin_list(registry);
    __android_log_print(ANDROID_LOG_INFO, kTag, "Registered %d GStreamer plugins", g_list_length(plugins));

    // Log plugin details for troubleshooting
    for (GList *item = plugins; item != nullptr; item = item->next) {
        GstPlugin *plugin = GST_PLUGIN(item->data);
        const char *name = gst_plugin_get_name(plugin);
        const char *version = gst_plugin_get_version(plugin);
        __android_log_print(ANDROID_LOG_INFO, kTag, "  Plugin: %s (v%s)", name, version);
    }

    g_list_free(plugins);

    g_state.initialized = true;
    logInfo("GStreamer initialized");
}

bool has_element_factory(const char *name)
{
    if (!name) return false;
    GstElementFactory *factory = gst_element_factory_find(name);
    if (!factory) return false;
    gst_object_unref(factory);
    return true;
}

std::string diagnose_gstreamer_unlocked()
{
    std::string out;
    out += "plugins:";

    const char *pluginNames[] = {
        "coreelements",
        "app",
        "videotestsrc",
        "autodetect",
        "opengl",
        "videoconvertscale",
        "androidmedia",
        "ahc",
        "ndk",
    };
    for (const char *p : pluginNames) {
        GstPlugin *plugin = gst_registry_find_plugin(gst_registry_get(), p);
        out += "\n- ";
        out += p;
        out += ": ";
        out += (plugin ? "yes" : "no");
        if (plugin) gst_object_unref(plugin);
    }

    out += "\n\nelements:";
    const char *elementNames[] = {
        "ahc2src",
        "ahcsrc",
        "androidvideosource",
        "autovideosrc",
        "videotestsrc",
        "videoconvert",
        "videoscale",
        "glimagesink",
        "glupload",
        "glcolorconvert",
        "appsink",
    };
    for (const char *e : elementNames) {
        out += "\n- ";
        out += e;
        out += ": ";
        out += (has_element_factory(e) ? "yes" : "no");
    }

    return out;
}

bool ensure_first_element_exists_unlocked(const std::string &pipelineDesc)
{
    // Only the first element: the app's pipelines always start with their source.
    std::string first = pipelineDesc;
    const size_t bang = first.find('!');
    if (bang != std::string::npos) first = first.substr(0, bang);

    const size_t start = first.find_first_not_of(" \t\n\r");
    if (start == std::string::npos) {
        setLastError("Pipeline string has no elements");
        return false;
    }
    first = first.substr(start);

    const size_t end = first.find_last_not_of(" \t\n\r");
    if (end != std::string::npos) first = first.substr(0, end + 1);

    const size_t ws = first.find_first_of(" \t\n\r");
    const std::string factoryName = (ws == std::string::npos) ? first : first.substr(0, ws);

    GstElementFactory *factory = gst_element_factory_find(factoryName.c_str());
    if (!factory) {
        setLastError(std::string("Missing GStreamer element: ") + factoryName);
        appendLastError("Diagnose:\n" + diagnose_gstreamer_unlocked());
        return false;
    }
    gst_object_unref(factory);
    return true;
}

void release_pipeline_unlocked()
{
    if (g_state.pipeline) {
        gst_element_set_state(g_state.pipeline, GST_STATE_NULL);
        gst_object_unref(g_state.pipeline);
        g_state.pipeline = nullptr;
    }
}

void release_window_unlocked()
{
    if (g_state.window) {
        ANativeWindow_release(g_state.window);
        g_state.window = nullptr;
    }
}

bool bind_overlay(GstElement *pipeline, ANativeWindow *window)
{
    GstElement *overlay = nullptr;
    GstElement *appsink = nullptr;

    GstIterator *it = gst_bin_iterate_elements(GST_BIN(pipeline));
    GValue item = G_VALUE_INIT;
    while (gst_iterator_next(it, &item) == GST_ITERATOR_OK) {
        GstElement *element = GST_ELEMENT(g_value_get_object(&item));
        const gchar *element_name = gst_element_get_name(element);

        // Check for video overlay sink (e.g., glimagesink)
        if (GST_IS_VIDEO_OVERLAY(element)) {
            overlay = element;
            __android_log_print(
              ANDROID_LOG_INFO, kTag, "Found glimagesink: %s", element_name ? element_name : "unknown");
            g_value_reset(&item);
            break;
        }

        // Check for appsink by element factory name or by element name
        if (!appsink) {
            bool is_appsink = false;

            // Check by factory name
            GstElementFactory *factory = gst_element_get_factory(element);
            if (factory) {
                const gchar *factory_name = gst_plugin_feature_get_name(GST_PLUGIN_FEATURE(factory));
                if (factory_name && std::string(factory_name) == "appsink") { is_appsink = true; }
            }

            // Also check by element name (in case factory lookup fails)
            if (!is_appsink && element_name && std::string(element_name) == "sink") {
                is_appsink = true;
                __android_log_print(ANDROID_LOG_WARN, kTag, "Assuming element 'sink' is appsink based on name");
            }

            if (is_appsink) {
                appsink = element;
                __android_log_print(
                  ANDROID_LOG_INFO, kTag, "Found appsink: %s", element_name ? element_name : "unknown");
            }
        }

        g_value_reset(&item);
    }
    gst_iterator_free(it);

    // If we have a video overlay, bind the window handle to it
    if (overlay) {
        gst_video_overlay_set_window_handle(GST_VIDEO_OVERLAY(overlay), reinterpret_cast<guintptr>(window));
        logInfo("Bound window to glimagesink overlay");
        return true;
    }

    // If we have an appsink but no video overlay, that's OK (appsink doesn't need window handle)
    if (appsink) {
        logInfo("Using appsink sink (no window overlay required)");
        return true;
    }

    // Neither glimagesink nor appsink found
    __android_log_print(ANDROID_LOG_ERROR, kTag, "No video sink (glimagesink or appsink) found in pipeline");
    return false;
}

/// Waits for [target]; still ASYNC when the time runs out or a command newer than [command] comes.
GstStateChangeReturn wait_for_state(GstElement *element, GstState target, GstClockTime timeout, int command)
{
    GstStateChangeReturn ret = GST_STATE_CHANGE_ASYNC;
    guint64 timeoutMs = timeout / 1000000;// Convert nanoseconds to milliseconds
    guint64 maxWait = 15000;// 15 seconds maximum
    if (timeoutMs > maxWait) timeoutMs = maxWait;

    // Use polling instead of blocking wait
    guint64 startMs = g_get_monotonic_time() / 1000;
    guint64 pollIntervalMs = 100;// Poll every 100ms

    while (ret == GST_STATE_CHANGE_ASYNC) {
        GstState current, pending;
        ret = gst_element_get_state(element, &current, &pending, 0);// Non-blocking query

        if (current == target) { return GST_STATE_CHANGE_SUCCESS; }

        guint64 elapsedMs = (g_get_monotonic_time() / 1000) - startMs;
        if (elapsedMs >= timeoutMs || replaced(command)) break;

        // Small sleep to avoid busy-waiting
        g_usleep(pollIntervalMs * 1000);
    }

    return ret;
}

GstElement *find_factory(GstElement *pipeline, const char *factoryName)
{
    GstElement *found = nullptr;
    GstIterator *it = gst_bin_iterate_elements(GST_BIN(pipeline));
    GValue item = G_VALUE_INIT;
    while (gst_iterator_next(it, &item) == GST_ITERATOR_OK) {
        GstElement *element = GST_ELEMENT(g_value_get_object(&item));
        const gchar *factory = gst_plugin_feature_get_name(GST_PLUGIN_FEATURE(gst_element_get_factory(element)));
        if (factory && std::string(factory) == factoryName) {
            found = GST_ELEMENT(gst_object_ref(element));
            g_value_reset(&item);
            break;
        }
        g_value_reset(&item);
    }
    gst_iterator_free(it);
    return found;
}

extern "C" JNIEXPORT void JNICALL Java_com_example_kataglyphis_1native_1inference_GStreamerNative_init(JNIEnv *env,
  jclass /*clazz*/,
  jobject context)
{
    std::lock_guard<std::mutex> lock(g_mutex);

#ifdef GST_ANDROIDMEDIA_AVAILABLE
    // Must precede gst_amc_jni_initialize() in ensure_gst_init_unlocked, or androidmedia cannot load Java classes.
    if (!g_jni_vm_set) {
        JavaVM *vm = nullptr;
        if (env && env->GetJavaVM(&vm) == JNI_OK && vm) {
            gst_amc_jni_set_java_vm(vm);
            g_jni_vm_set = true;
            __android_log_print(ANDROID_LOG_INFO, kTag, "Set JavaVM for GStreamer: %p", vm);
        } else {
            __android_log_print(ANDROID_LOG_ERROR, kTag, "Failed to get JavaVM from JNIEnv");
        }
    }
#endif

    (void)context;
    ensure_gst_init_unlocked();
}

extern "C" JNIEXPORT jboolean JNICALL
  Java_com_example_kataglyphis_1native_1inference_GStreamerNative_create(JNIEnv *env, jclass /*clazz*/, jobject surface)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    // A page that tries again makes a new texture; the pipeline drawing on the old window goes before the window does.
    release_pipeline_unlocked();
    release_window_unlocked();
    if (!surface) {
        setLastError("Surface is null");
        return JNI_FALSE;
    }

    g_state.window = ANativeWindow_fromSurface(env, surface);
    if (!g_state.window) {
        setLastError("Failed to acquire ANativeWindow");
        return JNI_FALSE;
    }
    return JNI_TRUE;
}

extern "C" JNIEXPORT jstring JNICALL Java_com_example_kataglyphis_1native_1inference_GStreamerNative_getLastError(
  JNIEnv *env,
  jclass /*clazz*/)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return env->NewStringUTF(g_last_error.c_str());
}

extern "C" JNIEXPORT jstring JNICALL Java_com_example_kataglyphis_1native_1inference_GStreamerNative_diagnose(
  JNIEnv *env,
  jclass /*clazz*/)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    ensure_gst_init_unlocked();
    const std::string report = diagnose_gstreamer_unlocked();
    return env->NewStringUTF(report.c_str());
}

extern "C" JNIEXPORT jboolean JNICALL Java_com_example_kataglyphis_1native_1inference_GStreamerNative_setPipeline(
  JNIEnv *env,
  jclass /*clazz*/,
  jstring pipelineStr,
  jint command)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    ensure_gst_init_unlocked();
    g_last_error.clear();

    if (replaced(command)) {
        setLastError(kReplaced);
        return JNI_FALSE;
    }

    if (!g_state.window) {
        setLastError("Window not created before setPipeline");
        return JNI_FALSE;
    }

    const char *cStr = env->GetStringUTFChars(pipelineStr, nullptr);
    std::string pipelineDesc(cStr ? cStr : "");
    if (cStr) env->ReleaseStringUTFChars(pipelineStr, cStr);

    if (pipelineDesc.empty()) {
        setLastError("Pipeline string is empty");
        return JNI_FALSE;
    }

    // Fast-fail for missing source elements to avoid 15 s ASYNC waits.
    if (!ensure_first_element_exists_unlocked(pipelineDesc)) return JNI_FALSE;

    release_pipeline_unlocked();

    GError *err = nullptr;
    GstElement *pipeline = gst_parse_launch(pipelineDesc.c_str(), &err);
    if (!pipeline) {
        setLastError("gst_parse_launch returned null");
        if (err) {
            __android_log_print(ANDROID_LOG_ERROR, kTag, "parse error: %s", err->message);
            setLastError(std::string("parse error: ") + err->message);
            g_error_free(err);
        }
        return JNI_FALSE;
    }
    // A missing element still yields a partial pipeline that plays half-linked (TP-W5.3's appsink): refuse it.
    if (err) {
        __android_log_print(ANDROID_LOG_ERROR, kTag, "parse error: %s", err->message);
        setLastError(std::string("parse error: ") + err->message);
        g_error_free(err);
        gst_object_unref(pipeline);
        return JNI_FALSE;
    }

    // Only a glimagesink needs the window bound; an appsink feeds a Flutter texture.
    GstElement *overlay = nullptr;
    GstIterator *it = gst_bin_iterate_elements(GST_BIN(pipeline));
    GValue item = G_VALUE_INIT;
    bool hasVideoSink = false;

    while (gst_iterator_next(it, &item) == GST_ITERATOR_OK) {
        GstElement *element = GST_ELEMENT(g_value_get_object(&item));
        // Check for both overlay sinks (glimagesink) and app sinks
        if (GST_IS_VIDEO_OVERLAY(element) || GST_IS_APP_SINK(element)) {
            hasVideoSink = true;
            if (overlay == nullptr && GST_IS_VIDEO_OVERLAY(element)) { overlay = element; }
        }
        g_value_reset(&item);
    }
    gst_iterator_free(it);

    if (!hasVideoSink) {
        setLastError("No video sink (glimagesink or appsink) found in pipeline");
        gst_object_unref(pipeline);
        return JNI_FALSE;
    }

    // Only bind overlay if we found a video overlay sink
    if (overlay && g_state.window) {
        if (!bind_overlay(pipeline, g_state.window)) {
            setLastError("Failed to bind video overlay");
            gst_object_unref(pipeline);
            return JNI_FALSE;
        }
    }

    // Force READY first to avoid sticky pending states on reuse
    gst_element_set_state(pipeline, GST_STATE_READY);

    GstStateChangeReturn ret = gst_element_set_state(pipeline, GST_STATE_PAUSED);
    __android_log_print(ANDROID_LOG_INFO, kTag, "setPipeline set_state(PAUSED): %s", stateChangeReturnToStr(ret));
    if (ret == GST_STATE_CHANGE_FAILURE) {
        setLastError("Failed to preroll pipeline");

        // Capture detailed element errors (e.g. camera open failures) from the bus.
        GstBus *bus = gst_element_get_bus(pipeline);
        logBusMessagesWithWait(bus, 500000000);// 500ms
        if (bus) gst_object_unref(bus);

        gst_element_set_state(pipeline, GST_STATE_NULL);
        gst_object_unref(pipeline);
        return JNI_FALSE;
    }

    if (ret == GST_STATE_CHANGE_ASYNC) {
        // wait_for_state caps every wait at 15 s, so that is what a slow device or caps negotiation gets.
        GstStateChangeReturn waitRet = wait_for_state(pipeline, GST_STATE_PAUSED, GST_SECOND * 15, command);
        __android_log_print(
          ANDROID_LOG_INFO, kTag, "setPipeline wait_for_state(PAUSED): %s", stateChangeReturnToStr(waitRet));
        ret = waitRet;

        if (ret == GST_STATE_CHANGE_ASYNC && !replaced(command)) {
            setLastError("Pipeline still ASYNC after 15s - caps negotiation failed or source unavailable");

            // Try to get more detailed error info from bus
            GstBus *bus = gst_element_get_bus(pipeline);
            logBusMessagesWithWait(bus, 100000000);// 100ms
            if (bus) gst_object_unref(bus);

            appendLastError("Diagnose:\n" + diagnose_gstreamer_unlocked());
        }
    }

    // Only accept SUCCESS or NO_PREROLL as valid results
    if (ret == GST_STATE_CHANGE_FAILURE || ret == GST_STATE_CHANGE_ASYNC) {
        appendLastError(replaced(command) ? kReplaced : "Pipeline failed to reach PAUSED state");
        gst_element_set_state(pipeline, GST_STATE_NULL);
        gst_object_unref(pipeline);
        return JNI_FALSE;
    }

    watch_source(pipeline);
    g_state.pipeline = pipeline;
    return JNI_TRUE;
}

extern "C" JNIEXPORT jboolean JNICALL
  Java_com_example_kataglyphis_1native_1inference_GStreamerNative_play(JNIEnv * /*env*/, jclass /*clazz*/, jint command)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    if (!g_state.pipeline) return JNI_FALSE;
    GstStateChangeReturn ret = gst_element_set_state(g_state.pipeline, GST_STATE_PLAYING);
    __android_log_print(ANDROID_LOG_INFO, kTag, "play set_state(PLAYING): %s", stateChangeReturnToStr(ret));

    if (ret == GST_STATE_CHANGE_ASYNC) {
        GstStateChangeReturn waitRet = wait_for_state(g_state.pipeline, GST_STATE_PLAYING, GST_SECOND * 10, command);
        __android_log_print(
          ANDROID_LOG_INFO, kTag, "play wait_for_state(PLAYING): %s", stateChangeReturnToStr(waitRet));
        ret = waitRet;
    }

    // A wait that ran out is no start: the page would show "Playing" over a pipeline that never got there.
    if (ret == GST_STATE_CHANGE_FAILURE || ret == GST_STATE_CHANGE_ASYNC) {
        if (replaced(command)) {
            setLastError(kReplaced);
            return JNI_FALSE;
        }
        setLastError(ret == GST_STATE_CHANGE_ASYNC ? "Pipeline still ASYNC after 10s on the way to PLAYING"
                                                   : "Failed to set pipeline to PLAYING");
        GstBus *bus = gst_element_get_bus(g_state.pipeline);
        logBusMessagesWithWait(bus, 500000000);// 500ms
        if (bus) gst_object_unref(bus);
        return JNI_FALSE;
    }

    g_last_buffer_us = g_get_monotonic_time();
    return JNI_TRUE;
}

// Why the pipeline gives no more pictures, or null while it does; the page asks while it says "Playing".
extern "C" JNIEXPORT jstring JNICALL
  Java_com_example_kataglyphis_1native_1inference_GStreamerNative_failure(JNIEnv *env, jclass /*clazz*/, jint silentMs)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    if (!g_state.pipeline) return env->NewStringUTF("no pipeline");

    std::string reason;
    const auto ends = static_cast<GstMessageType>(GST_MESSAGE_ERROR | GST_MESSAGE_EOS);
    GstBus *bus = gst_element_get_bus(g_state.pipeline);
    while (GstMessage *msg = gst_bus_pop_filtered(bus, ends)) {
        const bool error = GST_MESSAGE_TYPE(msg) == GST_MESSAGE_ERROR;
        const std::string line =
          error ? messageText(msg, "error", gst_message_parse_error) : std::string("the source ended");
        logError(line.c_str());
        // The first error is the cause; the ones after it only say that the stream stopped.
        if (reason.empty()) reason = line;
        gst_message_unref(msg);
    }
    gst_object_unref(bus);

    const gint64 silent = (g_get_monotonic_time() - g_last_buffer_us) / 1000;
    if (reason.empty() && silent > silentMs) {
        reason = "no frame for " + std::to_string(silent) + " ms";
        logError(reason.c_str());
    }
    return reason.empty() ? nullptr : env->NewStringUTF(reason.c_str());
}

// Numbers a new command, and ends the wait of the one that runs. Never takes g_mutex: the platform thread calls it.
extern "C" JNIEXPORT jint JNICALL Java_com_example_kataglyphis_1native_1inference_GStreamerNative_supersede(
  JNIEnv * /*env*/,
  jclass /*clazz*/)
{ return ++g_newest_command; }

extern "C" JNIEXPORT jboolean JNICALL Java_com_example_kataglyphis_1native_1inference_GStreamerNative_pause(
  JNIEnv * /*env*/,
  jclass /*clazz*/,
  jint command)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    if (!g_state.pipeline) return JNI_FALSE;
    GstStateChangeReturn ret = gst_element_set_state(g_state.pipeline, GST_STATE_PAUSED);
    __android_log_print(ANDROID_LOG_INFO, kTag, "pause set_state(PAUSED): %s", stateChangeReturnToStr(ret));

    if (ret == GST_STATE_CHANGE_ASYNC) {
        GstStateChangeReturn waitRet = wait_for_state(g_state.pipeline, GST_STATE_PAUSED, GST_SECOND * 10, command);
        __android_log_print(
          ANDROID_LOG_INFO, kTag, "pause wait_for_state(PAUSED): %s", stateChangeReturnToStr(waitRet));
        ret = waitRet;
    }

    return ret != GST_STATE_CHANGE_FAILURE;
}

extern "C" JNIEXPORT jboolean JNICALL Java_com_example_kataglyphis_1native_1inference_GStreamerNative_stop(
  JNIEnv * /*env*/,
  jclass /*clazz*/)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    release_pipeline_unlocked();
    return JNI_TRUE;
}

extern "C" JNIEXPORT jboolean JNICALL Java_com_example_kataglyphis_1native_1inference_GStreamerNative_setColor(
  JNIEnv * /*env*/,
  jclass /*clazz*/,
  jint r,
  jint g,
  jint b)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    if (!g_state.pipeline) return JNI_FALSE;

    GstElement *src = find_factory(g_state.pipeline, "videotestsrc");
    if (!src) return JNI_FALSE;

    guint32 color = (0xFFu << 24) | ((static_cast<guint32>(r) & 0xFFu) << 16) | ((static_cast<guint32>(g) & 0xFFu) << 8)
                    | (static_cast<guint32>(b) & 0xFFu);
    g_object_set(src, "foreground-color", color, NULL);
    gst_object_unref(src);
    return JNI_TRUE;
}

// TP-W5.3: the detector's newest RGBA frame from `appsink name=frames`, pulled outside g_mutex so play/stop never wait.
extern "C" JNIEXPORT jbyteArray JNICALL Java_com_example_kataglyphis_1native_1inference_GStreamerNative_latestFrame(
  JNIEnv *env,
  jclass /*clazz*/,
  jintArray dims)
{
    GstElement *sink = nullptr;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        if (g_state.pipeline) sink = gst_bin_get_by_name(GST_BIN(g_state.pipeline), "frames");
    }
    if (!sink) return nullptr;
    GstSample *sample =
      GST_IS_APP_SINK(sink) ? gst_app_sink_try_pull_sample(GST_APP_SINK(sink), 100 * GST_MSECOND) : nullptr;
    gst_object_unref(sink);
    if (!sample) return nullptr;

    jbyteArray out = nullptr;
    GstVideoInfo info;
    GstBuffer *buffer = gst_sample_get_buffer(sample);
    GstMapInfo map;
    if (buffer && gst_video_info_from_caps(&info, gst_sample_get_caps(sample))
        && GST_VIDEO_INFO_FORMAT(&info) == GST_VIDEO_FORMAT_RGBA && gst_buffer_map(buffer, &map, GST_MAP_READ)) {
        const int width = GST_VIDEO_INFO_WIDTH(&info);
        const int height = GST_VIDEO_INFO_HEIGHT(&info);
        const int stride = GST_VIDEO_INFO_PLANE_STRIDE(&info, 0);
        const gsize row = static_cast<gsize>(width) * 4;
        if (static_cast<gsize>(stride) * (height - 1) + row <= map.size) {
            out = env->NewByteArray(static_cast<jsize>(row * height));
            for (int y = 0; out && y < height; ++y) {
                env->SetByteArrayRegion(out,
                  static_cast<jsize>(row * y),
                  static_cast<jsize>(row),
                  reinterpret_cast<const jbyte *>(map.data + static_cast<gsize>(stride) * y));
            }
            const jint size[2] = { width, height };
            if (out) env->SetIntArrayRegion(dims, 0, 2, size);
        }
        gst_buffer_unmap(buffer, &map);
    }
    gst_sample_unref(sample);
    return out;
}

extern "C" JNIEXPORT void JNICALL Java_com_example_kataglyphis_1native_1inference_GStreamerNative_dispose(
  JNIEnv * /*env*/,
  jclass /*clazz*/)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    release_pipeline_unlocked();
    release_window_unlocked();
    g_state.initialized = true;// keep gst initialized to avoid re-init issues
}

}// namespace
