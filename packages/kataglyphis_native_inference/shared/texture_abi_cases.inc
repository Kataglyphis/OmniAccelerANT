// The texture C ABI's behaviour (OxidANT abi/texture.json) as the store's gtest and both plugins' gtests run it.
// Each defines AbiTexture, whose frame() is what Flutter would show.

// A copy, because the next frame may reuse the buffer Flutter was handed.
struct AbiFrame
{
    uint32_t width = 0;
    uint32_t height = 0;
    std::vector<uint8_t> bytes;
};

static AbiFrame shown(AbiTexture &texture)
{
    const FrameStore::Frame frame = texture.frame();
    return { frame.width, frame.height, { frame.rgba, frame.rgba + FrameBytes(frame.width, frame.height) } };
}

TEST(TextureAbi, ANewTextureShowsItsColourOpaqueUntilAFrameArrives)
{
    AbiTexture texture(2, 1, 10, 20, 30);
    const AbiFrame frame = shown(texture);
    EXPECT_EQ(frame.width, 2U);
    EXPECT_EQ(frame.height, 1U);
    EXPECT_EQ(frame.bytes, (std::vector<uint8_t>{ 10, 20, 30, 255, 10, 20, 30, 255 }));
}

TEST(TextureAbi, OnlyARegisteredIdTakesAFrame)
{
    const std::vector<uint8_t> pixel{ 1, 2, 3, 4 };
    EXPECT_EQ(knt_push_frame(7101, pixel.data(), 1, 1), KNT_UNKNOWN_TEXTURE);
    AbiTexture texture(1, 1, 0, 0, 0);
    texture.register_as(7101);
    EXPECT_EQ(knt_push_frame(7101, pixel.data(), 1, 1), KNT_OK);
    texture.unregister();
    EXPECT_EQ(knt_push_frame(7101, pixel.data(), 1, 1), KNT_UNKNOWN_TEXTURE);
}

// Without unregister(): a late frame must not reach the freed texture.
TEST(TextureAbi, AFrameAfterTheTexturesEndIsRefused)
{
    const std::vector<uint8_t> pixel{ 1, 2, 3, 4 };
    {
        AbiTexture texture(1, 1, 0, 0, 0);
        texture.register_as(7107);
        ASSERT_EQ(knt_push_frame(7107, pixel.data(), 1, 1), KNT_OK);
    }
    EXPECT_EQ(knt_push_frame(7107, pixel.data(), 1, 1), KNT_UNKNOWN_TEXTURE);
}

TEST(TextureAbi, BadArgumentsAreRefusedAndChangeNothing)
{
    AbiTexture texture(1, 1, 9, 9, 9);
    texture.register_as(7102);
    const std::vector<uint8_t> pixel{ 1, 2, 3, 4 };
    EXPECT_EQ(knt_push_frame(7102, nullptr, 1, 1), KNT_BAD_ARGUMENTS);
    EXPECT_EQ(knt_push_frame(7102, pixel.data(), 0, 1), KNT_BAD_ARGUMENTS);
    EXPECT_EQ(knt_push_frame(7102, pixel.data(), 1, 0), KNT_BAD_ARGUMENTS);
    EXPECT_FALSE(texture.has_pushed());
    EXPECT_EQ(shown(texture).bytes, (std::vector<uint8_t>{ 9, 9, 9, 255 }));
}

// 2^31 x 2^31 x 4 wraps a 64-bit size_t to 0, so an unchecked copy of nothing would be reported as that frame.
TEST(TextureAbi, ASizeWhoseByteCountWrapsIsRefusedAndChangesNothing)
{
    AbiTexture texture(1, 1, 9, 9, 9);
    texture.register_as(7106);
    const std::vector<uint8_t> pixel{ 1, 2, 3, 4 };
    EXPECT_EQ(knt_push_frame(7106, pixel.data(), 1U << 31, 1U << 31), KNT_BAD_ARGUMENTS);
    EXPECT_EQ(knt_push_frame(7106, pixel.data(), UINT32_MAX, UINT32_MAX), KNT_BAD_ARGUMENTS);
    EXPECT_EQ(shown(texture).bytes, (std::vector<uint8_t>{ 9, 9, 9, 255 }));
}

// One row fewer than above fits size_t, but no machine has the memory: a code, not a C++ exception into Rust.
TEST(TextureAbi, AFrameWithoutMemoryIsRefusedAndTheLastOneStays)
{
    AbiTexture texture(1, 1, 0, 0, 0);
    texture.register_as(7108);
    const std::vector<uint8_t> pixel{ 1, 2, 3, 4 };
    ASSERT_EQ(knt_push_frame(7108, pixel.data(), 1, 1), KNT_OK);
    EXPECT_EQ(knt_push_frame(7108, pixel.data(), 1U << 31, (1U << 31) - 1U), KNT_COPY_FAILED);
    const AbiFrame frame = shown(texture);
    EXPECT_EQ(frame.width, 1U);
    EXPECT_EQ(frame.height, 1U);
    EXPECT_EQ(frame.bytes, pixel);
}

// Owner decision 2026-11-13: Windows is the rule, so the texture takes the pushed frame's size and its alpha as sent.
TEST(TextureAbi, APushedFrameWinsAtItsOwnSizeWithItsAlphaAsSent)
{
    AbiTexture texture(4, 4, 0, 0, 255);
    texture.register_as(7103);
    EXPECT_FALSE(texture.has_pushed());
    const std::vector<uint8_t> wide{ 10, 20, 30, 0, 40, 50, 60, 128, 70, 80, 90, 255 };
    ASSERT_EQ(knt_push_frame(7103, wide.data(), 3, 1), KNT_OK);
    EXPECT_TRUE(texture.has_pushed());
    AbiFrame frame = shown(texture);
    EXPECT_EQ(frame.width, 3U);
    EXPECT_EQ(frame.height, 1U);
    EXPECT_EQ(frame.bytes, wide);
    const std::vector<uint8_t> tall{ 1, 2, 3, 4, 5, 6, 7, 8 };
    ASSERT_EQ(knt_push_frame(7103, tall.data(), 1, 2), KNT_OK);
    frame = shown(texture);
    EXPECT_EQ(frame.width, 1U);
    EXPECT_EQ(frame.height, 2U);
    EXPECT_EQ(frame.bytes, tall);
}

// Flutter also asks when no frame came, and must not get the buffer it handed back.
TEST(TextureAbi, ATakenFrameStaysUntilTheNext)
{
    AbiTexture texture(1, 1, 0, 0, 0);
    texture.register_as(7109);
    for (uint8_t value = 1; value < 4; ++value) {
        const std::vector<uint8_t> pixel(4, value);
        ASSERT_EQ(knt_push_frame(7109, pixel.data(), 1, 1), KNT_OK);
        EXPECT_EQ(shown(texture).bytes, pixel);
        EXPECT_EQ(shown(texture).bytes, pixel);
    }
}

// Waits for another thread's first frame; false after ten seconds without one.
static bool pushed_in_time(const AbiTexture &texture)
{
    const auto deadline = std::chrono::steady_clock::now() + std::chrono::seconds(10);
    while (!texture.has_pushed() && std::chrono::steady_clock::now() < deadline) { std::this_thread::yield(); }
    return texture.has_pushed();
}

// The capture thread pushes while the raster thread reads.
TEST(TextureAbi, AFrameReadWhileOthersArePushedIsWhole)
{
    AbiTexture texture(1, 1, 255, 255, 255);
    texture.register_as(7110);
    std::atomic<bool> stop{ false };
    std::thread producer([&stop] {
        int32_t answer = KNT_OK;
        // Every byte is 256 less the side, so parts of two frames never pass for one.
        for (uint32_t side = 1; answer == KNT_OK && !stop; side = side % 48U + 1U) {
            const std::vector<uint8_t> rgba(FrameBytes(side, side), static_cast<uint8_t>(256U - side));
            answer = knt_push_frame(7110, rgba.data(), side, side);
        }
        EXPECT_EQ(answer, KNT_OK);
    });
    EXPECT_TRUE(pushed_in_time(texture));
    for (int read = 0; read < 2000 && !::testing::Test::HasFailure(); ++read) {
        const AbiFrame frame = shown(texture);
        const uint32_t side = frame.width;
        const std::vector<uint8_t> whole(FrameBytes(side, side), static_cast<uint8_t>(256U - side));
        EXPECT_TRUE(frame.height == side && frame.bytes == whole) << "read " << read << ", side " << side;
    }
    stop = true;
    producer.join();
}

// The plugin unregisters, then frees, while the capture thread still pushes: the copy in flight must end first.
TEST(TextureAbi, ATextureMayGoWhileAFrameIsCopiedIn)
{
    // Large enough that the pushing thread is nearly always inside the copy.
    const std::vector<uint8_t> rgba(FrameBytes(1024, 1024), 1);
    for (int round = 0; round < 20 && !::testing::Test::HasFailure(); ++round) {
        std::atomic<bool> gone{ false };
        std::thread producer;
        {
            AbiTexture texture(1, 1, 0, 0, 0);
            texture.register_as(7111);
            producer = std::thread([&rgba, &gone] {
                while (!gone && knt_push_frame(7111, rgba.data(), 1024, 1024) == KNT_OK) {}
            });
            EXPECT_TRUE(pushed_in_time(texture));
            texture.unregister();
        }
        gone = true;
        producer.join();
        EXPECT_EQ(knt_push_frame(7111, rgba.data(), 1024, 1024), KNT_UNKNOWN_TEXTURE);
    }
}

// Raw mt19937 output, not a distribution, so both standard libraries replay the same 300 steps.
TEST(TextureAbi, SeededPushesOfRandomSizesNullBuffersAndUnknownIdsKeepTheLastGoodFrame)
{
    AbiTexture texture(1, 1, 0, 0, 0);
    texture.register_as(7104);
    std::mt19937 random(20261128U);
    AbiFrame last{ 1, 1, { 0, 0, 0, 255 } };
    for (int step = 0; step < 300; ++step) {
        const auto kind = static_cast<uint32_t>(random() % 4U);
        auto width = static_cast<uint32_t>(random() % 48U + 1U);
        auto height = static_cast<uint32_t>(random() % 48U + 1U);
        std::vector<uint8_t> rgba(static_cast<size_t>(width) * height * 4U);
        for (uint8_t &value : rgba) { value = static_cast<uint8_t>(random()); }
        // After the fill, so a zero side still comes with a real buffer and only the size check can refuse it.
        if (kind == 3U) { (random() % 2U == 0U ? width : height) = 0U; }
        // 7105 is never registered; a zero side and a null buffer go to the registered id.
        const int64_t id = kind == 1U ? 7105 : 7104;
        const uint8_t *data = kind == 2U ? nullptr : rgba.data();
        const int32_t expected = kind == 0U ? KNT_OK : (kind == 1U ? KNT_UNKNOWN_TEXTURE : KNT_BAD_ARGUMENTS);
        ASSERT_EQ(knt_push_frame(id, data, width, height), expected) << "step " << step << ", kind " << kind;
        if (kind == 0U) { last = AbiFrame{ width, height, rgba }; }
        const AbiFrame frame = shown(texture);
        ASSERT_EQ(frame.width, last.width) << "step " << step;
        ASSERT_EQ(frame.height, last.height) << "step " << step;
        ASSERT_EQ(frame.bytes, last.bytes) << "step " << step;
    }
}
