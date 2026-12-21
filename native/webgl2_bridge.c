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

/* GLES3 interp_to_native signature stubs */
void _sig_v() { }
void _sig_vi(int a) { }
void _sig_vii(int a, int b) { }
void _sig_viii(int a, int b, int c) { }
void _sig_viiii(int a, int b, int c, int d) { }
void _sig_viiiii(int a, int b, int c, int d, int e) { }
void _sig_viiiiii(int a, int b, int c, int d, int e, int f) { }
void _sig_viiiiiii(int a, int b, int c, int d, int e, int f, int g) { }
void _sig_viiiiiiii(int a, int b, int c, int d, int e, int f, int g, int h) { }
void _sig_viiiiiiiii(int a, int b, int c, int d, int e, int f, int g, int h, int i) { }
void _sig_viiiiiiiiii(int a, int b, int c, int d, int e, int f, int g, int h, int i, int j) { }
void _sig_vf(float a) { }
void _sig_vff(float a, float b) { }
void _sig_vfff(float a, float b, float c) { }
void _sig_vffff(float a, float b, float c, float d) { }
void _sig_vif(int a, float b) { }
void _sig_viff(int a, float b, float c) { }
void _sig_vifff(int a, float b, float c, float d) { }
void _sig_viffff(int a, float b, float c, float d, float e) { }
void _sig_viif(int a, int b, float c) { }
void _sig_viiif(int a, int b, int c, float d) { }
void _sig_viiff(int a, int b, float c, float d) { }
void _sig_viifff(int a, int b, float c, float d, float e) { }
void _sig_viiffff(int a, int b, float c, float d, float e, float f) { }
void _sig_viifii(int a, int b, int c, int d) { }
void _sig_viiiiif(int a, int b, int c, int d, int e, float f) { }
void _sig_viiiiiii_p(int a, int b, int c, int d, int e, int f, int g, int h, void* p) { }
void _sig_viiiiiiip(int a, int b, int c, int d, int e, int f, int g, void* p) { }
void _sig_viiiiip(int a, int b, int c, int d, int e, void* p) { }
void _sig_viiiip(int a, int b, int c, int d, void* p) { }
void _sig_viiip(int a, int b, int c, void* p) { }
void _sig_viip(int a, int b, void* p) { }
void _sig_vip(int a, void* p) { }
void _sig_vp(void* p) { }
void _sig_vpl(void* a, long long b) { }
void _sig_viili(int a, void* b, void* c, int d) { }
void _sig_viil(int a, void* b, long long c) { }
void _sig_viilp(int a, void* b, void* c, void* d) { }
void _sig_viiip_f(int a, int b, int c, void* p, int e) { }
void _sig_viiiip_2(int a, int b, int c, int d, int e, void* p) { }
void _sig_viiiiiiii_2(int a, int b, int c, int d, int e, int f, int g, int h, int i, int j, int k) { }
int _sig_i() { return 0; }
int _sig_ii(int a) { return 0; }
int _sig_iii(int a, int b) { return 0; }
int _sig_iiii(int a, int b, int c) { return 0; }
int _sig_iip(int a, void* p) { return 0; }
int _sig_iiip(int a, int b, void* p) { return 0; }
int _sig_ip(void* p) { return 0; }
void* _sig_pi(int a) { return 0; }
void* _sig_pii(int a, int b) { return 0; }
void* _sig_piii(int a, int b, int c) { return 0; }
unsigned char _sig_bi(int a) { return 0; }
unsigned int _sig_ui() { return 0; }
unsigned int _sig_uii(unsigned int a, unsigned int b) { return 0; }
