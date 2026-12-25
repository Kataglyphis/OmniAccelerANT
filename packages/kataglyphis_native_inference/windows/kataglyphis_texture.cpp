#include "kataglyphis_texture.h"

#include <windows.h>

#include <utility>

namespace kataglyphis_native_inference {

KataglyphisTexture::KataglyphisTexture(std::unique_ptr<FrameStore> frames) : frames_(std::move(frames))
{ OutputDebugStringA("[kataglyphis_texture] Constructor called\n"); }

KataglyphisTexture::~KataglyphisTexture() { OutputDebugStringA("[kataglyphis_texture] Destructor called\n"); }

void KataglyphisTexture::SetTextureRegistrar(flutter::TextureRegistrar *registrar) { texture_registrar_ = registrar; }

void KataglyphisTexture::MarkFrameAvailable()
{
    if (texture_registrar_ && texture_id_ >= 0) { texture_registrar_->MarkTextureFrameAvailable(texture_id_); }
}

const FlutterDesktopPixelBuffer *KataglyphisTexture::CopyPixelBufferCallback(size_t /*width*/, size_t /*height*/)
{
    const FrameStore::Frame frame = frames_->Take();
    pixel_buffer_.buffer = frame.rgba;
    pixel_buffer_.width = frame.width;
    pixel_buffer_.height = frame.height;
    pixel_buffer_.release_callback = nullptr;
    pixel_buffer_.release_context = nullptr;
    return &pixel_buffer_;
}

flutter::TextureVariant KataglyphisTexture::GetTextureVariant()
{
    return flutter::TextureVariant(
      flutter::PixelBufferTexture([this](size_t width, size_t height) -> const FlutterDesktopPixelBuffer * {
          return this->CopyPixelBufferCallback(width, height);
      }));
}

void KataglyphisTexture::SetColor(uint8_t r, uint8_t g, uint8_t b)
{
    OutputDebugStringA("[kataglyphis_texture] SetColor called\n");
    frames_->SetColor(r, g, b);
    MarkFrameAvailable();
}

void KataglyphisTexture::RegisterPushTarget(int64_t texture_id)
{
    PushTargets::Register(texture_id, frames_.get(), [this](uint32_t, uint32_t) { MarkFrameAvailable(); });
}

void KataglyphisTexture::UnregisterPushTarget() { PushTargets::Unregister(frames_.get()); }

}// namespace kataglyphis_native_inference

int32_t knt_push_frame(int64_t texture_id, const uint8_t *rgba, uint32_t width, uint32_t height)
{ return kataglyphis_native_inference::PushTargets::Push(texture_id, rgba, width, height); }

int32_t knt_api_version() { return KNT_API_VERSION; }
