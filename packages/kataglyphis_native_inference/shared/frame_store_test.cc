#include "frame_store.h"

#include <gtest/gtest.h>

#include <atomic>
#include <chrono>
#include <cstddef>
#include <cstdint>
#include <memory>
#include <random>
#include <thread>
#include <utility>
#include <vector>

// No Flutter header here: both plugins' gtests build this file, and any C++17 compiler with googletest runs it alone.

// ASan ends the process on an allocation no machine can serve, which is a case here.
extern "C" const char *__asan_default_options();
extern "C" const char *__asan_default_options() { return "allocator_may_return_null=1"; }

namespace kataglyphis_native_inference {
namespace {

    // The shared cases call the C ABI by name; alone, the store answers them without a plugin's export.
    int32_t knt_push_frame(int64_t texture_id, const uint8_t *rgba, uint32_t width, uint32_t height)
    { return PushTargets::Push(texture_id, rgba, width, height); }

    void Ignore(uint32_t /*width*/, uint32_t /*height*/) {}

    // The store's side of the shared cases, read as a plugin's raster thread reads it.
    class AbiTexture
    {
      public:
        AbiTexture(uint32_t width, uint32_t height, uint8_t r, uint8_t g, uint8_t b)
          : frames_(FrameStore::Create(width, height, r, g, b))
        {}

        void register_as(int64_t id) { PushTargets::Register(id, frames_.get(), Ignore); }
        void unregister() { PushTargets::Unregister(frames_.get()); }
        bool has_pushed() const { return frames_->HasPushedFrame(); }
        FrameStore::Frame frame() { return frames_->Take(); }

      private:
        std::unique_ptr<FrameStore> frames_;
    };

// Its own suite name, because the plugin's run of the same cases is in this executable too.
#define TextureAbi FrameStoreAbi
#include "texture_abi_cases.inc"
#undef TextureAbi

    TEST(FrameStore, FrameBytesIsZeroForAZeroSideAndForACountSizeTCannotHold)
    {
        EXPECT_EQ(FrameBytes(3, 2), size_t{ 24 });
        EXPECT_EQ(FrameBytes(0, 7), size_t{ 0 });
        EXPECT_EQ(FrameBytes(7, 0), size_t{ 0 });
        // In uint32_t, 65536 x 65536 wrapped to 0.
        EXPECT_EQ(FrameBytes(65536, 65536), size_t{ 1 } << 34);
        // In size_t, 2^31 x 2^31 x 4 wraps to 0; one row fewer is the largest that fits.
        EXPECT_EQ(FrameBytes(1U << 31, (1U << 31) - 1U), SIZE_MAX - (size_t{ 1 } << 33) + 1U);
        EXPECT_EQ(FrameBytes(1U << 31, 1U << 31), size_t{ 0 });
        EXPECT_EQ(FrameBytes(UINT32_MAX, UINT32_MAX), size_t{ 0 });
    }

    TEST(FrameStore, ARefusedSizeOrMissingMemoryGivesNoStore)
    {
        EXPECT_EQ(FrameStore::Create(0, 4, 1, 2, 3), nullptr);
        EXPECT_EQ(FrameStore::Create(1U << 31, 1U << 31, 1, 2, 3), nullptr);
        EXPECT_EQ(FrameStore::Create(1U << 31, (1U << 31) - 1U, 1, 2, 3), nullptr);
    }

    TEST(FrameStore, TwoBuffersTakeTurnsAndASmallerFrameNeedsNoNewOne)
    {
        const std::unique_ptr<FrameStore> store = FrameStore::Create(4, 4, 0, 0, 0);
        const std::vector<uint8_t> large(FrameBytes(4, 4), 1);
        const std::vector<uint8_t> small(FrameBytes(2, 1), 2);
        const uint8_t *first = store->Take().rgba;
        ASSERT_TRUE(store->Push(large.data(), 4, 4));
        const uint8_t *second = store->Take().rgba;
        EXPECT_NE(second, first);
        ASSERT_TRUE(store->Push(small.data(), 2, 1));
        EXPECT_EQ(store->Take().rgba, first);
        ASSERT_TRUE(store->Push(large.data(), 4, 4));
        EXPECT_EQ(store->Take().rgba, second);
    }

    TEST(FrameStore, AColourRepaintsTheNewestFramesSizeAndTheNextFrameWins)
    {
        const std::unique_ptr<FrameStore> store = FrameStore::Create(4, 4, 0, 0, 0);
        const std::vector<uint8_t> pushed{ 1, 2, 3, 4, 5, 6, 7, 8 };
        ASSERT_TRUE(store->Push(pushed.data(), 1, 2));
        store->SetColor(7, 8, 9);
        FrameStore::Frame frame = store->Take();
        EXPECT_EQ(frame.width, 1U);
        EXPECT_EQ(frame.height, 2U);
        EXPECT_EQ(
          std::vector<uint8_t>(frame.rgba, frame.rgba + 8), (std::vector<uint8_t>{ 7, 8, 9, 255, 7, 8, 9, 255 }));
        store->SetColor(1, 1, 1);
        ASSERT_TRUE(store->Push(pushed.data(), 2, 1));
        frame = store->Take();
        EXPECT_EQ(frame.width, 2U);
        EXPECT_EQ(std::vector<uint8_t>(frame.rgba, frame.rgba + 8), pushed);
        EXPECT_TRUE(store->HasPushedFrame());
    }

    TEST(PushTargets, OnlyAnAcceptedFrameIsAnnouncedWithItsSize)
    {
        const std::unique_ptr<FrameStore> store = FrameStore::Create(1, 1, 0, 0, 0);
        std::vector<std::pair<uint32_t, uint32_t>> announced;
        PushTargets::Register(
          7201, store.get(), [&announced](uint32_t width, uint32_t height) { announced.emplace_back(width, height); });
        const std::vector<uint8_t> rgba(FrameBytes(3, 2), 1);
        EXPECT_EQ(PushTargets::Push(7201, nullptr, 3, 2), KNT_BAD_ARGUMENTS);
        EXPECT_EQ(PushTargets::Push(7201, rgba.data(), 1U << 31, (1U << 31) - 1U), KNT_COPY_FAILED);
        EXPECT_EQ(PushTargets::Push(7201, rgba.data(), 3, 2), KNT_OK);
        EXPECT_EQ(announced, (std::vector<std::pair<uint32_t, uint32_t>>{ { 3, 2 } }));
    }

    TEST(PushTargets, AnOldTexturesEndLeavesTheOneThatGotItsId)
    {
        std::unique_ptr<FrameStore> old_store = FrameStore::Create(1, 1, 0, 0, 0);
        const std::unique_ptr<FrameStore> new_store = FrameStore::Create(1, 1, 0, 0, 0);
        PushTargets::Register(7202, old_store.get(), Ignore);
        PushTargets::Register(7202, new_store.get(), Ignore);
        old_store.reset();
        const std::vector<uint8_t> pixel{ 1, 2, 3, 4 };
        EXPECT_EQ(PushTargets::Push(7202, pixel.data(), 1, 1), KNT_OK);
        EXPECT_TRUE(new_store->HasPushedFrame());
    }

}// namespace
}// namespace kataglyphis_native_inference
