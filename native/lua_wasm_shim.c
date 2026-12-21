#include <stdint.h>

// Real Lua 5.4.7 C API declarations from liblua54.a
extern int   lua_setmetatable(void *L, int objindex);
extern int   lua_setiuservalue(void *L, int idx, int n);
extern void  luaL_traceback(void *L, void *L1, const char *msg, int level);
extern void  lua_toclose(void *L, int idx);
extern int   luaL_error(void *L, const char *fmt, ...);
extern int   lua_gc(void *L, int what, ...);

// Exact-signature shims matching KeraLua 1.4.1's P/Invoke declarations on WebAssembly (wasm32).
// Internal C callers in liblua54.a continue calling the real Lua 5.4 functions unmodified.
void wasm_shim_lua_setmetatable(void *L, int32_t objindex) {
    (void)lua_setmetatable(L, objindex);
}

void wasm_shim_lua_setiuservalue(void *L, int32_t idx, int32_t n) {
    (void)lua_setiuservalue(L, idx, n);
}

void *wasm_shim_luaL_traceback(void *L, void *L1, const char *msg, int32_t level) {
    luaL_traceback(L, L1, msg, level);
    return (void *)0;
}

void *wasm_shim_lua_toclose(void *L, int32_t idx) {
    lua_toclose(L, idx);
    return (void *)0;
}

int32_t wasm_shim_luaL_error(void *L, const char *msg) {
    return luaL_error(L, "%s", msg ? msg : "");
}

int32_t wasm_shim_lua_gc(void *L, int32_t what, int32_t data) {
    return lua_gc(L, what, data);
}
