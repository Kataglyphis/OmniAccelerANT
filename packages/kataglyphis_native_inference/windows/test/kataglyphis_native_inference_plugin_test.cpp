#include <flutter/method_call.h>
#include <flutter/method_result_functions.h>
#include <flutter/standard_method_codec.h>
#include <gtest/gtest.h>
#include <windows.h>

#include <atomic>
#include <chrono>
#include <cstdint>
#include <cstring>
#include <functional>
#include <memory>
#include <random>
#include <string>
#include <thread>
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

        // The Windows side of the shared cases: a KataglyphisTexture read the way Flutter's raster thread reads it.
        class AbiTexture
        {
          public:
            AbiTexture(uint32_t width, uint32_t height, uint8_t r, uint8_t g, uint8_t b)
              : texture_(FrameStore::Create(width, height, r, g, b))
            {}

            void register_as(int64_t id) { texture_.RegisterPushTarget(id); }
            void unregister() { texture_.UnregisterPushTarget(); }
            bool has_pushed() const { return texture_.HasPushedFrame(); }

            FrameStore::Frame frame()
            {
                const FlutterDesktopPixelBuffer *pixels = CopyFrame(texture_);
                if (pixels == nullptr) {
                    ADD_FAILURE() << "the texture handed Flutter no frame";
                    return {};
                }
                return { pixels->buffer, static_cast<uint32_t>(pixels->width), static_cast<uint32_t>(pixels->height) };
            }

          private:
            KataglyphisTexture texture_;
        };

    }// namespace

#include "../../shared/texture_abi_cases.inc"

    namespace {

        // Keeps what a texture tells Flutter.
        class FakeRegistrar : public flutter::TextureRegistrar
        {
          public:
            int64_t RegisterTexture(flutter::TextureVariant * /*texture*/) override { return 1; }
            bool MarkTextureFrameAvailable(int64_t texture_id) override
            {
                marked.push_back(texture_id);
                return true;
            }
            void UnregisterTexture(int64_t /*texture_id*/, std::function<void()> /*callback*/) override {}
            bool UnregisterTexture(int64_t /*texture_id*/) override { return true; }

            std::vector<int64_t> marked;
        };

    }// namespace

    TEST(KataglyphisTexture, FlutterHearsOfEveryAcceptedFrameAndOfAColour)
    {
        FakeRegistrar registrar;
        KataglyphisTexture texture(FrameStore::Create(1, 2, 0, 0, 0));
        texture.SetTextureRegistrar(&registrar);
        texture.set_texture_id(7301);
        texture.RegisterPushTarget(7301);
        const uint8_t pushed[] = { 50, 60, 70, 80, 90, 100, 110, 120 };
        EXPECT_EQ(knt_push_frame(7301, pushed, 1, 2), KNT_OK);
        EXPECT_EQ(knt_push_frame(7301, nullptr, 1, 2), KNT_BAD_ARGUMENTS);
        EXPECT_EQ(registrar.marked, (std::vector<int64_t>{ 7301 }));
        texture.SetColor(7, 8, 9);
        EXPECT_EQ(registrar.marked, (std::vector<int64_t>{ 7301, 7301 }));
        const FlutterDesktopPixelBuffer *frame = CopyFrame(texture);
        const uint8_t expected[] = { 7, 8, 9, 255, 7, 8, 9, 255 };
        EXPECT_EQ(std::memcmp(frame->buffer, expected, sizeof expected), 0);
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

    TEST(KataglyphisNativeInferencePlugin, ASizeWithoutTheMemoryIsCreateFailed)
    {
        // The allocation used to throw out of the method call.
        KataglyphisNativeInferencePlugin plugin;
        Reply reply;
        flutter::EncodableList size{ EncodableValue(INT32_MAX), EncodableValue(INT32_MAX) };
        plugin.HandleMethodCall(MethodCall("create", std::make_unique<EncodableValue>(size)), Recorder(reply));
        EXPECT_EQ(reply.error, "create_failed");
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
