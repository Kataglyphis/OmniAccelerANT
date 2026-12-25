#ifndef KATAGLYPHIS_FRAME_STORE_H_
#define KATAGLYPHIS_FRAME_STORE_H_

#include <array>
#include <cstddef>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <functional>
#include <iterator>
#include <map>
#include <memory>
#include <mutex>
#include <new>
#include <utility>

#include "kataglyphis_texture_abi.h"

namespace kataglyphis_native_inference {

inline constexpr size_t kBytesPerPixel = 4;

/// Bytes of one packed RGBA frame, or 0 for a zero side or a count size_t cannot hold: 2^31 x 2^31 x 4 wraps to 0.
constexpr size_t FrameBytes(uint32_t width, uint32_t height)
{
    if (width == 0 || height > SIZE_MAX / kBytesPerPixel / width) { return 0; }
    return static_cast<size_t>(width) * height * kBytesPerPixel;
}

/// One texture's frames, without Flutter: a producer fills one buffer while Flutter shows the other.
class FrameStore
{
  public:
    struct Frame
    {
        const uint8_t *rgba;
        uint32_t width;
        uint32_t height;
    };

    /// Shows one opaque colour until a frame arrives; nullptr for a size FrameBytes refuses or without the memory.
    static std::unique_ptr<FrameStore> Create(uint32_t width, uint32_t height, uint8_t r, uint8_t g, uint8_t b) noexcept
    {
        std::unique_ptr<FrameStore> store(new (std::nothrow) FrameStore);
        if (!store || !Fit(store->shown_, width, height)) { return nullptr; }
        store->SetColor(r, g, b);
        return store;
    }

    /// Also leaves PushTargets, as a backstop for an owner that did not unregister.
    ~FrameStore();

    FrameStore(const FrameStore &) = delete;
    FrameStore &operator=(const FrameStore &) = delete;

    /// Copies FrameBytes(width, height) bytes in, alpha as sent; false without the memory, and the last frame stays.
    bool Push(const uint8_t *rgba, uint32_t width, uint32_t height) noexcept
    {
        std::lock_guard<std::mutex> lock(mutex_);
        if (!Fit(pushed_, width, height)) { return false; }
        std::memcpy(pushed_.bytes.get(), rgba, FrameBytes(width, height));
        fresh_ = true;
        has_pushed_ = true;
        has_color_ = false;
        return true;
    }

    /// Paints the newest frame's size in one opaque colour; the next frame replaces it.
    void SetColor(uint8_t r, uint8_t g, uint8_t b) noexcept
    {
        std::lock_guard<std::mutex> lock(mutex_);
        color_ = { r, g, b, 255 };
        has_color_ = true;
    }

    /// What Flutter shows now, valid until the next call; only the raster thread may ask.
    Frame Take() noexcept
    {
        std::lock_guard<std::mutex> lock(mutex_);
        // Taken, not copied: Flutter uploads a frame before it asks again, so the producer may fill the old one.
        if (fresh_) {
            std::swap(shown_, pushed_);
            fresh_ = false;
        }
        // Painted here, because the raster thread may be reading the shown buffer whenever SetColor runs.
        if (has_color_) {
            const size_t bytes = FrameBytes(shown_.width, shown_.height);
            for (size_t i = 0; i < bytes; i += kBytesPerPixel) {
                std::memcpy(shown_.bytes.get() + i, color_.data(), kBytesPerPixel);
            }
            has_color_ = false;
        }
        return { shown_.bytes.get(), shown_.width, shown_.height };
    }

    /// Whether a frame was ever pushed: the proof the integration test reads that one crossed the C ABI.
    bool HasPushedFrame() const noexcept
    {
        std::lock_guard<std::mutex> lock(mutex_);
        return has_pushed_;
    }

  private:
    struct Free
    {
        void operator()(uint8_t *bytes) const noexcept { std::free(bytes); }
    };

    // malloc, not new: without the memory it answers null, and no C++ exception may reach knt_push_frame's Rust caller.
    using Bytes = std::unique_ptr<uint8_t[], Free>;

    struct Buffer
    {
        Bytes bytes;
        size_t capacity = 0;
        uint32_t width = 0;
        uint32_t height = 0;
    };

    FrameStore() = default;

    // Grows and never shrinks; false for a refused size or without the memory, and then changes nothing.
    static bool Fit(Buffer &buffer, uint32_t width, uint32_t height) noexcept
    {
        const size_t needed = FrameBytes(width, height);
        if (needed == 0) { return false; }
        if (buffer.capacity < needed) {
            Bytes grown(static_cast<uint8_t *>(std::malloc(needed)));
            if (!grown) { return false; }
            buffer.bytes = std::move(grown);
            buffer.capacity = needed;
        }
        buffer.width = width;
        buffer.height = height;
        return true;
    }

    // Guards everything below.
    mutable std::mutex mutex_;
    Buffer pushed_;
    Buffer shown_;
    // A pushed frame that Take has not swapped in yet.
    bool fresh_ = false;
    bool has_pushed_ = false;
    bool has_color_ = false;
    std::array<uint8_t, kBytesPerPixel> color_{};
};

/// The knt_push_frame C ABI's texture ids: register once Flutter gave one, unregister before the texture goes.
class PushTargets
{
  public:
    /// Told of every accepted frame and its size, on the pushing thread.
    using FrameAvailable = std::function<void(uint32_t width, uint32_t height)>;

    static void Register(int64_t texture_id, FrameStore *store, FrameAvailable frame_available)
    {
        PushTargets &self = Instance();
        std::lock_guard<std::mutex> lock(self.mutex_);
        self.targets_[texture_id] = { store, std::move(frame_available) };
    }

    /// By store, not by id: Flutter's ids are addresses, so a freed texture's id can come back.
    static void Unregister(const FrameStore *store) noexcept
    {
        PushTargets &self = Instance();
        std::lock_guard<std::mutex> lock(self.mutex_);
        for (auto it = self.targets_.begin(); it != self.targets_.end();) {
            it = it->second.store == store ? self.targets_.erase(it) : std::next(it);
        }
    }

    /// The body of knt_push_frame on every desktop.
    static int32_t Push(int64_t texture_id, const uint8_t *rgba, uint32_t width, uint32_t height) noexcept
    {
        if (!rgba || FrameBytes(width, height) == 0) { return KNT_BAD_ARGUMENTS; }
        PushTargets &self = Instance();
        // Held across the copy and the call, so the texture cannot be destroyed in between.
        std::lock_guard<std::mutex> lock(self.mutex_);
        const auto it = self.targets_.find(texture_id);
        if (it == self.targets_.end()) { return KNT_UNKNOWN_TEXTURE; }
        if (!it->second.store->Push(rgba, width, height)) { return KNT_COPY_FAILED; }
        it->second.frame_available(width, height);
        return KNT_OK;
    }

  private:
    struct Target
    {
        FrameStore *store;
        FrameAvailable frame_available;
    };

    PushTargets() = default;

    static PushTargets &Instance()
    {
        // Never destroyed: the capture thread may push until the process is gone.
        static PushTargets &targets = *new PushTargets;
        return targets;
    }

    std::mutex mutex_;
    std::map<int64_t, Target> targets_;
};

inline FrameStore::~FrameStore() { PushTargets::Unregister(this); }

}// namespace kataglyphis_native_inference

#endif// KATAGLYPHIS_FRAME_STORE_H_
