# OpenTaiko 1:1 WebAssembly Port (.NET 10 / browser-wasm / Emscripten 3.1.56)

1:1 WebAssembly port of [0auBSQ/OpenTaiko](https://github.com/0auBSQ/OpenTaiko) (pinned upstream commit `0291c8ed3617750fc1e6da79c18f6e8a3a56c31b`).

## Architecture
- `FDK` and `OpenTaiko` compiled unmodified as 1:1 C# libraries (`BuildingAsLibrary=true`) with minimal `OperatingSystem.IsBrowser()` host guards recorded in `patches/`.
- Target: `.NET 10.0` (`browser-wasm`, `wasm-tools`, Emscripten `3.1.56`).
- Native dependencies:
  - `liblua54.a` (Lua 5.4.7, Emscripten 3.1.56, `ldo.c` compiled via `em++ -fwasm-exceptions -msimd128` for zero `setjmp`/`longjmp` imports)
  - `liblmdb.a` (LMDB 0.9.33, Emscripten 3.1.56, `-fwasm-exceptions -msimd128 -DMDB_USE_ROBUST=0 -DMDB_USE_POSIX_MUTEX=1`)
  - `e_sqlite3.a` (SQLite 3.53.0 via `SQLitePCLRaw.lib.e_sqlite3` `2.1.13`; standalone `native/lib/libe_sqlite3.a` 3.49.1 also included)
  - `SkiaSharp.NativeAssets.WebAssembly` `2.88.8` (`3.1.34/simd,st`)
  - `HarfBuzzSharp.NativeAssets.WebAssembly` `7.3.0.2` (`3.1.34/simd,st`)
  - WebGL2 bridge (`native/webgl2_bridge.c`, `WasmGLContext.cs`, `GLES3Signatures.cs` + Emscripten `-lGL-webgl2-full_es3-getprocaddr` for `Silk.NET.OpenGLES`)
  - Web Audio API bridge (`CSoundDeviceWebAudio.cs` / `JSImport` + `wwwroot/js/web-audio.js`)

## Checkpoints
- [x] **Checkpoint 1**: Build `liblua54.a`, `liblmdb.a`, `libe_sqlite3.a` with .NET 10 Emscripten 3.1.56.
- [x] **Checkpoint 2**: Minimal `OperatingSystem.IsBrowser()` guards (`patches/opentaiko-browser-wasm.patch`, 13 files) & `OpenTaiko.Wasm` project scaffold.
- [x] **Checkpoint 3**: WebGL2 bridge, Web Audio bridge, Keyboard/Touch input bridge.
- [x] **Checkpoint 4**: `dotnet publish -c Release` (`EXIT=0`, zero undefined symbols, `dotnet.native.wasm` ~11 MB raw / 3.0 MB brotli / 3.9 MB gzip).
- [x] **Checkpoint 5**: Headless Chrome (`SwiftShader WebGL2`) boot & runtime verification (`InitEngine: OK`, OpenTaiko `0.7.0.28` `CSystemError` stage rendered via WebGL2 + SkiaSharp + HarfBuzzSharp).
- [x] **Checkpoint 6**: Full `OpenTaiko-src` (source + `System/Open-World Memories`, `Lang`, `Global`, `Databases`, `Songs`, `FFmpeg`, `Libs`) committed directly in-repo with self-contained repo-relative `csproj` paths.
- [x] **Checkpoint 7**:
  - Vendored `NLua 1.7.3` (`vendor/NLua.Wasm/`) with all 29 `[MonoPInvokeCallback]` attributes enabled for `.NET 10 browser-wasm` (`58` `wasm_native_to_interp_NLua_*` entries emitted).
  - Fixed all 6 `KeraLua 1.4.1` vs Lua `5.4.7` WebAssembly ABI signature mismatches via `native/lua_wasm_shim.c` + `_PatchKeraLuaPInvokeTable` (`lua_setmetatable`, `lua_setiuservalue`, `luaL_traceback`, `lua_toclose`, `luaL_error`, `lua_gc` inserted in sorted order for Mono `bsearch`).
  - Added browser guards for `DiscordRpcClient`, `HttpEventReporter`, `NativeLibraryCheck` (`FFmpeg`), and synchronous `CEnumSongs` (`StartLoadSystemSound` / `StartEnumFromDisk`).
  - Added `scripts/generate-fs-manifest.py` + `scripts/serve-wasm.py` (HTTP Range support) + async parallel MEMFS preloader (`1443/1443` core assets, `146.5 MB`) in `wwwroot/main.js`.
  - **Verified in headless Chrome (`SwiftShader WebGL2`)**:
    - `VerifyNativeDeps: lua54=OK(Lua 5.4) | NLua=OK(3) | lmdb=OK(0.9.33 LMDB 0.9.33: (May 21, 2024)) | e_sqlite3=OK(3053003) | SkiaSharp=OK(4x4) | HarfBuzzSharp=OK(len=2)`
    - `SkinPath設定: /opentaiko/System/Open-World Memories/` -> `Skin successfully initialized.`
    - `起動ステージの活性化を完了しました。` -> `InitEngine: OK` -> `Rendered frame #1 (stage=StartUp)`
    - `<Lua Log>: myroom: baked 51/22 shop thumbnails` (real Lua + SkiaSharp + WebGL2 execution)

- [x] **Checkpoint 8**: WebGL2 stabilization (`CTexture.SetTextureWrapMode` fixed for deferred `Pointer == 0` textures; `webglErrors` reduced from 256+ to **0**). Verified via Playwright + headless Chrome (`SwiftShader WebGL2`): `0` WebGL errors, `0` page errors, `AudioContext (state=running, sampleRate=44100)`, screenshot captured (`docs/screenshots/01_StartUp.png`).

## Verified Headless Chrome Output
![OpenTaiko WASM 1:1 StartUp Stage](docs/screenshots/01_StartUp.png)

- Runtime: `.NET 10.0.16, OS: Browser, Arch: Wasm`
- NativeDeps: `lua54=OK(Lua 5.4) | NLua=OK(3) | lmdb=OK(0.9.33 LMDB 0.9.33: (May 21, 2024)) | e_sqlite3=OK(3053003) | SkiaSharp=OK(4x4) | HarfBuzzSharp=OK(len=2)`
- WebGL2: `OpenGL ES 3.0 (WebGL 2.0 (OpenGL ES 3.0 Chromium))` — `0` errors
- OpenTaiko: `InitWithExternalContext complete (1280x720)` -> `InitEngine: OK` -> `StartUp` rendering `MODULES ... transition ai_link (load) (1/136)`

> Details: see [CHECKPOINT_REPORT.md](CHECKPOINT_REPORT.md) and [COMPATIBILITY_MATRIX.md](COMPATIBILITY_MATRIX.md). Next: Checkpoint 9 (`StartUp` -> `Title` complete transition).
