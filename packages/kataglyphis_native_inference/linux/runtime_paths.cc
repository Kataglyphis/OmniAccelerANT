// ELF constructor: runs at load, before any reader. See docs/source/camera-streaming.md § Relocatable Linux bundles

#include <dirent.h>
#include <dlfcn.h>
#include <sys/stat.h>

#include <cstdio>
#include <cstdlib>
#include <string>

namespace {

bool path_exists(const std::string &path)
{
    struct stat info{};
    return ::stat(path.c_str(), &info) == 0;
}

void set_if_present(const char *name, const std::string &value)
{
    if (value.empty() || ::getenv(name) != nullptr) { return; }
    ::setenv(name, value.c_str(), 1);
}

// The only ONNX file in a bundle's model directory, whose name its models.lock decides; empty with none or several.
std::string bundled_model(const std::string &directory)
{
    DIR *entries = ::opendir(directory.c_str());
    if (entries == nullptr) { return {}; }
    std::string found;
    int count = 0;
    while (const dirent *entry = ::readdir(entries)) {
        const std::string name = entry->d_name;
        if (name.size() > 5 && name.ends_with(".onnx")) {
            found = directory + "/" + name;
            ++count;
        }
    }
    ::closedir(entries);
    return count == 1 ? found : std::string{};
}

// This shared object's directory; empty (trust nothing) when dladdr cannot say.
std::string module_directory()
{
    Dl_info info{};
    if (::dladdr(reinterpret_cast<void *>(&module_directory), &info) == 0 || info.dli_fname == nullptr) { return {}; }
    const std::string path = info.dli_fname;
    const std::size_t slash = path.find_last_of('/');
    if (slash == std::string::npos) { return {}; }
    return path.substr(0, slash);
}

#ifdef KATAGLYPHIS_DEFAULT_ORT_DEVICE
// Whether `device` is the package's provider, or one card of it such as cuda:1.
bool is_package_device(const std::string &device)
{
    const std::string provider = KATAGLYPHIS_DEFAULT_ORT_DEVICE;
    if (device == provider) { return true; }
    const std::string prefix = provider + ":";
    return device.size() > prefix.size() && device.compare(0, prefix.size(), prefix) == 0
           && device.find_first_not_of("0123456789", prefix.size()) == std::string::npos;
}
#endif

void configure_bundle_paths()
{
#ifdef KATAGLYPHIS_DEFAULT_ORT_DEVICE
    set_if_present("KATAGLYPHIS_ORT_DEVICE", KATAGLYPHIS_DEFAULT_ORT_DEVICE);
    const char *device = ::getenv("KATAGLYPHIS_ORT_DEVICE");
    if (device != nullptr) {
        std::string normalized_device(device);
        for (char &character : normalized_device) {
            if (character >= 'A' && character <= 'Z') { character += 'a' - 'A'; }
        }
        const bool package_device = is_package_device(normalized_device);
        if (normalized_device != "cpu" && normalized_device != "auto" && !package_device) {
            std::fprintf(stderr, "Unsupported KATAGLYPHIS_ORT_DEVICE for this GPU package: %s\n", device);
            std::exit(EXIT_FAILURE);
        }
        if (package_device) { set_if_present("KATAGLYPHIS_ONNX_BACKEND", "ort"); }
    }
#endif
    const std::string dir = module_directory();
    if (dir.empty()) { return; }
    const std::string gst_plugins = dir + "/gstreamer-1.0";
    if (path_exists(gst_plugins)) {
        set_if_present("GST_PLUGIN_PATH", gst_plugins);
        // Only the bundled plugins: a distro's are built against another GStreamer than the one bundled here.
        if (::getenv("GST_PLUGIN_SYSTEM_PATH_1_0") == nullptr) { ::setenv("GST_PLUGIN_SYSTEM_PATH_1_0", "", 1); }
        if (::getenv("GST_PLUGIN_SYSTEM_PATH") == nullptr) { ::setenv("GST_PLUGIN_SYSTEM_PATH", "", 1); }
        // The bundle ships no plugin scanner, so a fork would fail, warn and scan in-process anyway.
        set_if_present("GST_REGISTRY_FORK", "no");
    }
    const std::string onnxruntime = dir + "/libonnxruntime.so";
    if (path_exists(onnxruntime)) { set_if_present("ORT_DYLIB_PATH", onnxruntime); }
    set_if_present("KATAGLYPHIS_ONNX_MODEL", bundled_model(dir + "/../data/resources/models"));
}

}// namespace

__attribute__((constructor)) static void kataglyphis_configure_bundle_paths() { configure_bundle_paths(); }
