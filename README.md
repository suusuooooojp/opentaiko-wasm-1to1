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

## Verified Headless Chrome Output
![OpenTaiko WASM 1:1 headless Chrome boot](chrome-boot.png)

- Runtime: `.NET 10.0.16, OS: Browser, Arch: Wasm`
- NativeDeps: `lua54=OK(Lua 5.4) | lmdb=OK(0.9.33 LMDB 0.9.33: (May 21, 2024)) | e_sqlite3=OK(3053003) | SkiaSharp=OK(4x4) | HarfBuzzSharp=OK(len=2)`
- WebGL2: `OpenGL ES 3.0 (WebGL 2.0 (OpenGL ES 3.0 Chromium))`
- OpenTaiko: `InitWithExternalContext complete (1280x720)` -> `InitEngine: OK` -> `Rendered frame #1` (and advancing frames)

> Note: No OpenTaiko skin pack is bundled in this repository, so OpenTaiko cleanly boots into its real 1:1 `Error Code 0002 (ENO_SKINNOTFOUND)` screen rendered by SkiaSharp + WebGL2.

