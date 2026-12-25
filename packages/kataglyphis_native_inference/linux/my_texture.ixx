module;

#include <cstdint>
#include <flutter_linux/flutter_linux.h>

export module kataglyphis.my_texture;

// Flutter's side of a FrameStore (shared/frame_store.h).
// nullptr when the frame's bytes do not fit size_t or cannot be allocated.
export FlTexture *my_texture_new(uint32_t width, uint32_t height, uint8_t r, uint8_t g, uint8_t b);

export void my_texture_set_texture_registrar(FlTexture *texture, FlTextureRegistrar *registrar);

// Lets the knt_push_frame C ABI reach the texture. The plugin registers it once
// fl_texture_registrar_register_texture has assigned its id, and unregisters it
// before the texture is destroyed.
export void my_texture_register_push_target(int64_t texture_id, FlTexture *texture);
export void my_texture_unregister_push_target(FlTexture *texture);
// TRUE once knt_push_frame has filled this texture: the proof the integration test reads.
export gboolean my_texture_has_pushed_frame(FlTexture *texture);
