#ifndef KATAGLYPHIS_TEXTURE_H_
#define KATAGLYPHIS_TEXTURE_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>
#include <flutter/texture_registrar.h>
#include <flutter_texture_registrar.h>

#include <cstdint>
#include <memory>
#include <string>

#include "../shared/frame_store.h"

namespace kataglyphis_native_inference {

/// CPU pixel-buffer texture fed by `knt_push_frame`; the Rust view drives the camera, so it has no pipeline methods.
class KataglyphisTexture
{
  public:
    /// Shows [frames], which must not be null; FrameStore::Create answers null for a size it cannot hold.
    explicit KataglyphisTexture(std::unique_ptr<FrameStore> frames);
    ~KataglyphisTexture();

    void SetColor(uint8_t r, uint8_t g, uint8_t b);

    /// Whether knt_push_frame has filled it; the integration test's proof that a frame crossed the C ABI.
    bool HasPushedFrame() const { return frames_->HasPushedFrame(); }

    int64_t texture_id() const { return texture_id_; }
    void set_texture_id(int64_t id) { texture_id_ = id; }

    void SetTextureRegistrar(flutter::TextureRegistrar *registrar);
    flutter::TextureVariant GetTextureVariant();

    /// Lets knt_push_frame reach this texture; register after RegisterTexture, unregister before destruction.
    void RegisterPushTarget(int64_t texture_id);
    void UnregisterPushTarget();

  private:
    const FlutterDesktopPixelBuffer *CopyPixelBufferCallback(size_t width, size_t height);
    void MarkFrameAvailable();

    int64_t texture_id_ = -1;
    flutter::TextureRegistrar *texture_registrar_ = nullptr;
    // Handed to Flutter by address, so it must outlive the callback's return.
    FlutterDesktopPixelBuffer pixel_buffer_ = {};
    // Last, so it is destroyed first and leaves the push registry while MarkFrameAvailable still works.
    std::unique_ptr<FrameStore> frames_;
};

}// namespace kataglyphis_native_inference

#endif// KATAGLYPHIS_TEXTURE_H_
