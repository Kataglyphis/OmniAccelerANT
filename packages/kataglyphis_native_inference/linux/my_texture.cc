module;

#include "../shared/frame_store.h"

#include <cstdint>
#include <flutter_linux/flutter_linux.h>
#include <memory>
#include <utility>

module kataglyphis.my_texture;

using kataglyphis_native_inference::FrameStore;
using kataglyphis_native_inference::PushTargets;

typedef struct _MyTexture MyTexture;
typedef struct _MyTextureClass MyTextureClass;

struct _MyTextureClass
{ FlPixelBufferTextureClass parent_class; };

#define MY_TYPE_TEXTURE (my_texture_get_type())
#define MY_TEXTURE(obj) (G_TYPE_CHECK_INSTANCE_CAST((obj), MY_TYPE_TEXTURE, MyTexture))
#define MY_IS_TEXTURE(obj) (G_TYPE_CHECK_INSTANCE_TYPE((obj), MY_TYPE_TEXTURE))

struct _MyTexture
{
    FlPixelBufferTexture parent_instance;

    // Owned, and a plain pointer because GObject allocates this struct without running constructors.
    FrameStore *frames;

    // Callback for texture updates
    FlTextureRegistrar *texture_registrar;

    gboolean logged_first_push;
};

G_DEFINE_TYPE(MyTexture, my_texture, fl_pixel_buffer_texture_get_type())

static gboolean mark_texture_frame_available_on_main(gpointer user_data)
{
    MyTexture *self = MY_TEXTURE(user_data);
    if (self->texture_registrar) {
        fl_texture_registrar_mark_texture_frame_available(self->texture_registrar, FL_TEXTURE(self));
    }
    g_object_unref(self);
    return G_SOURCE_REMOVE;
}

static void my_texture_dispose(GObject *object)
{
    MyTexture *self = MY_TEXTURE(object);
    delete std::exchange(self->frames, nullptr);
    G_OBJECT_CLASS(my_texture_parent_class)->dispose(object);
}

static gboolean my_texture_copy_pixels(FlPixelBufferTexture *texture,
  const uint8_t **out_buffer,
  uint32_t *width,
  uint32_t *height,
  GError **error)
{
    (void)error;
    MyTexture *self = MY_TEXTURE(texture);

    // Null only once disposed; failing makes Flutter skip the frame instead of crashing.
    if (!self->frames) { return FALSE; }

    const FrameStore::Frame frame = self->frames->Take();
    *out_buffer = frame.rgba;
    *width = frame.width;
    *height = frame.height;
    return TRUE;
}

static void my_texture_class_init(MyTextureClass *klass)
{
    G_OBJECT_CLASS(klass)->dispose = my_texture_dispose;
    FL_PIXEL_BUFFER_TEXTURE_CLASS(klass)->copy_pixels = my_texture_copy_pixels;
}

static void my_texture_init(MyTexture *self)
{
    self->frames = nullptr;
    self->texture_registrar = nullptr;
    self->logged_first_push = FALSE;
}

FlTexture *my_texture_new(uint32_t width, uint32_t height, uint8_t r, uint8_t g, uint8_t b)
{
    std::unique_ptr<FrameStore> frames = FrameStore::Create(width, height, r, g, b);
    if (!frames) {
        g_warning("[my_texture] cannot allocate a %ux%u RGBA texture", width, height);
        return nullptr;
    }
    MyTexture *self = MY_TEXTURE(g_object_new(my_texture_get_type(), nullptr));
    self->frames = frames.release();
    return FL_TEXTURE(self);
}

void my_texture_set_texture_registrar(FlTexture *texture, FlTextureRegistrar *registrar)
{
    MyTexture *self = MY_TEXTURE(texture);
    g_return_if_fail(MY_IS_TEXTURE(self));
    self->texture_registrar = registrar;
    g_message("[my_texture] texture registrar assigned");
}

void my_texture_register_push_target(int64_t texture_id, FlTexture *texture)
{
    g_return_if_fail(MY_IS_TEXTURE(texture));
    MyTexture *self = MY_TEXTURE(texture);
    PushTargets::Register(texture_id, self->frames, [self, texture_id](uint32_t width, uint32_t height) {
        if (!self->logged_first_push) {
            g_message("[my_texture] first pushed frame: %ux%u -> texture %" G_GINT64_FORMAT, width, height, texture_id);
            self->logged_first_push = TRUE;
        }
        // Must run on the main loop, not the capture thread; the ref keeps the texture alive until then.
        g_idle_add(mark_texture_frame_available_on_main, g_object_ref(self));
    });
}

void my_texture_unregister_push_target(FlTexture *texture)
{
    g_return_if_fail(MY_IS_TEXTURE(texture));
    PushTargets::Unregister(MY_TEXTURE(texture)->frames);
}

gboolean my_texture_has_pushed_frame(FlTexture *texture)
{
    g_return_val_if_fail(MY_IS_TEXTURE(texture), FALSE);
    return MY_TEXTURE(texture)->frames->HasPushedFrame();
}

extern "C" {

int32_t knt_push_frame(int64_t texture_id, const uint8_t *rgba, uint32_t width, uint32_t height)
{ return PushTargets::Push(texture_id, rgba, width, height); }

int32_t knt_api_version() { return KNT_API_VERSION; }

}// extern "C"
