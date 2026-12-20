#include <EGL/egl.h>
#include <GLES3/gl3.h>
#include <emscripten/html5.h>
#include <emscripten/html5_webgl.h>
#include <string.h>

static EMSCRIPTEN_WEBGL_CONTEXT_HANDLE g_webgl_ctx = 0;

int opentaiko_webgl2_init(const char* selector) {
    if (g_webgl_ctx > 0) {
        emscripten_webgl_make_context_current(g_webgl_ctx);
        return (int)g_webgl_ctx;
    }

    EmscriptenWebGLContextAttributes attrs;
    emscripten_webgl_init_context_attributes(&attrs);
    attrs.majorVersion = 2;
    attrs.minorVersion = 0;
    attrs.alpha = 0;
    attrs.depth = 1;
    attrs.stencil = 1;
    attrs.antialias = 0;
    attrs.preserveDrawingBuffer = 1;
    attrs.premultipliedAlpha = 0;
    attrs.enableExtensionsByDefault = 1;

    g_webgl_ctx = emscripten_webgl_create_context(selector, &attrs);
    if (g_webgl_ctx <= 0) {
        return (int)g_webgl_ctx;
    }

    EMSCRIPTEN_RESULT res = emscripten_webgl_make_context_current(g_webgl_ctx);
    if (res != EMSCRIPTEN_RESULT_SUCCESS) {
        return -100 + (int)res;
    }
    return (int)g_webgl_ctx;
}

int opentaiko_webgl2_make_current(void) {
    if (g_webgl_ctx <= 0) return -1;
    return (int)emscripten_webgl_make_context_current(g_webgl_ctx);
}

void opentaiko_webgl2_destroy(void) {
    if (g_webgl_ctx > 0) {
        emscripten_webgl_destroy_context(g_webgl_ctx);
        g_webgl_ctx = 0;
    }
}

void* opentaiko_webgl2_get_proc_address(const char* name) {
    if (!name || !name[0]) return NULL;
    void* p = (void*)eglGetProcAddress(name);
    if (p) return p;
    return NULL;
}

int opentaiko_webgl2_is_context_lost(void) {
    if (g_webgl_ctx <= 0) return 1;
    return emscripten_is_webgl_context_lost(g_webgl_ctx);
}
