#include <flutter/method_call.h>
#include <flutter/method_result_functions.h>
#include <flutter/standard_method_codec.h>
#include <gtest/gtest.h>
#include <windows.h>

#include <cstdint>
#include <cstring>
#include <memory>
#include <random>
#include <string>
#include <variant>
#include <vector>

#include "kataglyphis_native_inference_plugin.h"
#include "kataglyphis_texture.h"

namespace kataglyphis_native_inference {
namespace test {

    namespace {

        using flutter::EncodableValue;
        using flutter::MethodCall;
        using flutter::MethodResultFunctions;

        // The copy Flutter's raster thread takes, as GetTextureVariant hands it out.
        const FlutterDesktopPixelBuffer *CopyFrame(KataglyphisTexture &texture)
        {
            flutter::TextureVariant variant = texture.GetTextureVariant();
            return std::get<flutter::PixelBufferTexture>(variant).CopyPixelBuffer(0, 0);
        }

        // What CopyPixelBuffer hands Flutter for one frame, for the shared ABI cases.
        struct AbiFrame
        {
            uint32_t width = 0;
            uint32_t height = 0;
            std::vector<uint8_t> bytes;
        };

        // The Windows side of the shared cases: a KataglyphisTexture read the way Flutter's raster thread reads it.
        class AbiTexture
        {
          public:
            AbiTexture(uint32_t width, uint32_t height, uint8_t r, uint8_t g, uint8_t b)
              : texture_(width, height, r, g, b)
            {}

            void register_as(int64_t id) { RegisterPushTarget(id, &texture_); }
            static void unregister(int64_t id) { UnregisterPushTarget(id); }

            AbiFrame frame()
            {
                AbiFrame frame;
                const FlutterDesktopPixelBuffer *pixels = CopyFrame(texture_);
                if (pixels == nullptr) {
                    ADD_FAILURE() << "the texture handed Flutter no frame";
                    return frame;
                }
                frame.width = static_cast<uint32_t>(pixels->width);
                frame.height = static_cast<uint32_t>(pixels->height);
                frame.bytes.assign(pixels->buffer, pixels->buffer + (pixels->width * pixels->height * 4U));
                return frame;
            }

          private:
            KataglyphisTexture texture_;
        };

    }// namespace

#include "../../shared/texture_abi_cases.inc"

    TEST(KataglyphisTexture, BufferBytesDoesNotWrapAtTwoToTheThirtyTwoPixels)
    {
        // In uint32_t, 65536 x 65536 wrapped to 0, and a same-size PushFrame then copied 16 GiB into it.
        EXPECT_EQ(KataglyphisTexture::BufferBytes(65536, 65536), size_t{ 1 } << 34);
        EXPECT_EQ(KataglyphisTexture::BufferBytes(3, 2), size_t{ 24 });
        // In size_t, 2^31 x 2^31 x 4 wraps to 0; one row fewer is the largest that fits.
        EXPECT_EQ(KataglyphisTexture::BufferBytes(1U << 31, (1U << 31) - 1U), SIZE_MAX - (size_t{ 1 } << 33) + 1U);
        EXPECT_EQ(KataglyphisTexture::BufferBytes(1U << 31, 1U << 31), size_t{ 0 });
        EXPECT_EQ(KataglyphisTexture::BufferBytes(UINT32_MAX, UINT32_MAX), size_t{ 0 });
    }

    TEST(KataglyphisTexture, SetColorRepaintsEveryPixelOpaque)
    {
        KataglyphisTexture texture(1, 2, 0, 0, 0);
        texture.SetColor(7, 8, 9);
        const FlutterDesktopPixelBuffer *frame = CopyFrame(texture);
        const uint8_t expected[] = { 7, 8, 9, 255, 7, 8, 9, 255 };
        EXPECT_EQ(std::memcmp(frame->buffer, expected, sizeof expected), 0);
    }

    TEST(KataglyphisTexture, AFrameOfAnotherSizeResizesTheTextureAndBadArgumentsChangeNothing)
    {
        KataglyphisTexture texture(4, 4, 0, 0, 0);
        const uint8_t pushed[] = { 50, 60, 70, 80, 90, 100, 110, 120 };
        EXPECT_TRUE(texture.PushFrame(pushed, 1, 2));
        EXPECT_FALSE(texture.PushFrame(nullptr, 1, 2));
        EXPECT_FALSE(texture.PushFrame(pushed, 0, 2));
        const FlutterDesktopPixelBuffer *frame = CopyFrame(texture);
        EXPECT_EQ(frame->width, 1u);
        EXPECT_EQ(frame->height, 2u);
        EXPECT_EQ(std::memcmp(frame->buffer, pushed, sizeof pushed), 0);
    }

    TEST(KataglyphisTexture, HasPushedFrameTurnsTrueOnTheFirstAcceptedFrame)
    {
        KataglyphisTexture texture(2, 2, 0, 0, 255);
        const std::vector<uint8_t> green(16, 255);
        EXPECT_FALSE(texture.HasPushedFrame());
        EXPECT_FALSE(texture.PushFrame(nullptr, 2, 2));
        EXPECT_FALSE(texture.HasPushedFrame());
        EXPECT_TRUE(texture.PushFrame(green.data(), 2, 2));
        EXPECT_TRUE(texture.HasPushedFrame());
        texture.SetColor(1, 2, 3);
        EXPECT_TRUE(texture.HasPushedFrame());
    }

    namespace {

        // What one call answered: a value, an error code, or that the method is unknown.
        struct Reply
        {
            bool success = false;
            bool not_implemented = false;
            std::string error;
        };

        std::unique_ptr<MethodResultFunctions<>> Recorder(Reply &reply)
        {
            return std::make_unique<MethodResultFunctions<>>([&reply](const EncodableValue *) { reply.success = true; },
              [&reply](const std::string &code, const std::string &, const EncodableValue *) { reply.error = code; },
              [&reply]() { reply.not_implemented = true; });
        }

    }// namespace

    TEST(KataglyphisNativeInferencePlugin, AnUnknownMethodIsNotImplemented)
    {
        // It used to reach NotImplemented through a result already moved into the texture handler.
        KataglyphisNativeInferencePlugin plugin;
        Reply reply;
        plugin.HandleMethodCall(MethodCall("noSuchMethod", std::make_unique<EncodableValue>()), Recorder(reply));
        EXPECT_TRUE(reply.not_implemented);
        EXPECT_FALSE(reply.success);
        EXPECT_TRUE(reply.error.empty());
    }

    TEST(KataglyphisNativeInferencePlugin, ThePipelineMethodsAreNotImplementedOnWindows)
    {
        for (const char *method : { "setPipeline", "play", "pause", "stop" }) {
            KataglyphisNativeInferencePlugin plugin;
            Reply reply;
            plugin.HandleMethodCall(MethodCall(method, std::make_unique<EncodableValue>()), Recorder(reply));
            EXPECT_TRUE(reply.not_implemented) << method;
            EXPECT_TRUE(reply.error.empty()) << method;
        }
    }

    TEST(KataglyphisNativeInferencePlugin, ANegativeSizeIsBadArgs)
    {
        // Cast first, -1 became 4294967295 and passed the size check.
        KataglyphisNativeInferencePlugin plugin;
        Reply reply;
        flutter::EncodableList size{ EncodableValue(-1), EncodableValue(5) };
        plugin.HandleMethodCall(MethodCall("create", std::make_unique<EncodableValue>(size)), Recorder(reply));
        EXPECT_EQ(reply.error, "bad_args");
        EXPECT_FALSE(reply.success);
    }

    TEST(KataglyphisNativeInferencePlugin, HasPushedFrameIsFalseWithoutATexture)
    {
        KataglyphisNativeInferencePlugin plugin;
        bool answered = false;
        bool pushed = true;
        plugin.HandleMethodCall(MethodCall("hasPushedFrame", std::make_unique<EncodableValue>()),
          std::make_unique<MethodResultFunctions<>>(
            [&](const EncodableValue *value) {
                answered = true;
                pushed = std::get<bool>(*value);
            },
            nullptr,
            nullptr));
        EXPECT_TRUE(answered);
        EXPECT_FALSE(pushed);
    }

    TEST(KataglyphisNativeInferencePlugin, GetPlatformVersion)
    {
        KataglyphisNativeInferencePlugin plugin;
        // Save the reply value from the success callback.
        std::string result_string;
        plugin.HandleMethodCall(MethodCall("getPlatformVersion", std::make_unique<EncodableValue>()),
          std::make_unique<MethodResultFunctions<>>(
            [&result_string](const EncodableValue *result) { result_string = std::get<std::string>(*result); },
            nullptr,
            nullptr));

        // The exact string varies by host.
        EXPECT_TRUE(result_string.rfind("Windows ", 0) == 0);
    }

}// namespace test
}// namespace kataglyphis_native_inference
