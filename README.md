# OpenTaiko 1:1 WebAssembly Port (.NET 10 / browser-wasm / Emscripten 3.1.56)

1:1 WebAssembly port of [0auBSQ/OpenTaiko](https://github.com/0auBSQ/OpenTaiko) (pinned upstream commit `0291c8ed3617750fc1e6da79c18f6e8a3a56c31b`).

## Architecture
- `FDK` and `OpenTaiko` compiled unmodified as 1:1 C# libraries (`BuildingAsLibrary=true`) with minimal `OperatingSystem.IsBrowser()` host guards recorded in `patches/`.
- Target: `.NET 10.0` (`browser-wasm`, `wasm-tools`, Emscripten `3.1.56`).
- Native dependencies:
  - `liblua54.a` (Lua 5.4.7, Emscripten 3.1.56)
  - `liblmdb.a` (LMDB 0.9.33, Emscripten 3.1.56)
  - `libe_sqlite3.a` (SQLite 3.49.1, Emscripten 3.1.56)
  - `SkiaSharp.NativeAssets.WebAssembly` `2.88.8`
  - `HarfBuzzSharp.NativeAssets.WebAssembly` `7.3.0.2`
  - WebGL2 bridge (`IGLContext` + Emscripten EGL/GLES3 proc resolver for `Silk.NET.OpenGLES`)
  - Web Audio API bridge (`ISoundDevice` / `JSImport` + `web-audio.js`)

## Checkpoints
- [x] **Checkpoint 1**: Build `liblua54.a`, `liblmdb.a`, `libe_sqlite3.a` with .NET 10 Emscripten 3.1.56.
- [ ] **Checkpoint 2**: Minimal `OperatingSystem.IsBrowser()` guards & `OpenTaiko.Wasm` project scaffold.
- [ ] **Checkpoint 3**: WebGL2 bridge, Web Audio bridge, Keyboard/Touch input bridge.
- [ ] **Checkpoint 4**: `dotnet publish -c Release` & asset bundling.
- [ ] **Checkpoint 5**: Headless Chrome WebGL2 boot & runtime verification.
