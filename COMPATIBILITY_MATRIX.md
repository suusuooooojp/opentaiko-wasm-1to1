# COMPATIBILITY_MATRIX

| 機能 / モジュール | 状態 | 根拠 / メモ |
|---|---|---|
| .NET 10 browser-wasm / Emscripten 3.1.56 | 動作 | `dotnet publish -c Release -m:1` EXIT=0, `.NET 10.0.16` |
| Lua 5.4.7 (`liblua54.a`) | 動作 | `lua54=OK(Lua 5.4)` |
| NLua 1.7.3 (`vendor/NLua.Wasm/`) | 動作 | `NLua=OK(3)`, 29 `[MonoPInvokeCallback]`, 6 ABI shim 済み |
| LMDB 0.9.33 (`liblmdb.a`) | 動作 | `lmdb=OK(0.9.33 LMDB 0.9.33: (May 21, 2024))` |
| SQLite 3.53.0 (`e_sqlite3`) | 動作 | `e_sqlite3=OK(3053003)` |
| SkiaSharp 2.88.8 / HarfBuzzSharp 7.3.0.2 | 動作 | `SkiaSharp=OK(4x4)`, `HarfBuzzSharp=OK(len=2)` |
| WebGL2 描画 (`Silk.NET.OpenGLES`) | 動作 | `StartUp` にて `webglErrors=0`（`CTexture.SetTextureWrapMode` 修正済み） |
| 実スキン (`Open-World Memories`) | 動作 | `Skin successfully initialized.` / 136/136 boot modules `onStart` |
| StartUp ステージ | 動作 | `docs/screenshots/01_StartUp.png` 実画面確認済み |
| Title ステージ | 検証中 (CP9) | 次のチェックポイントで完全遷移検証 |
| アセットストリーミング | 一部動作 (CP10) | 1,443コアアセット (146.5MB) プリロード済み。段階ロード未実装 |
| Web Audio API | 初期化確認 (CP11) | `AudioContext (state=running, sampleRate=44100)`。実再生検証は CP11 |
| 入力システム (KB / Touch / Mouse / Gamepad) | 一部動作 (CP12) | KB ブリッジ配線済み。Touch/Gamepad/2P は CP12 |
| 選曲 / 譜面ロード (`.tja`) | 未検証 (CP13) | — |
| 演奏画面 | 未検証 (CP14) | — |
| リザルト / 保存 / 設定 | 未検証 (CP15–16) | — |
| 動画デコード (`FFmpeg.AutoGen`) | ブラウザ無効化 | `CVideoDecoder.LibraryDisabled = true` |
| DiscordRPC / HttpEventReporter | ブラウザ無効化 | `OperatingSystem.IsBrowser()` ガード |
