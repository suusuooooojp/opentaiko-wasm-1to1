# CHECKPOINT_REPORT

## Checkpoint 8 — WebGL2完全安定化（完了・検証済み）
- **対象エラー**: `WebGL: INVALID_OPERATION: texParameter: no texture bound to target`（Checkpoint 7時点で256件以上発生）
- **根本原因**: `OpenTaiko-src/FDK/src/04.Graphics/CTexture.cs` の `SetTextureWrapMode(TextureWrapMode wrapMode)` が、`Pointer == 0` の遅延ロードテクスチャ（`StartUp` 中の `CAsyncLoad` / モジュールロード時）に対しても `BindTexture(Texture2D, 0)` の後に `TexParameter(TextureWrapS / TextureWrapT)` を呼んでいた。
- **修正内容**:
  - `CTexture.SetTextureWrapMode`: `_wrapMode = wrapMode;` を先に保存し、`Pointer == 0` の場合は早期リターンするように修正（`Pointer` 生成・確定後に `_wrapMode` が正しく適用される）。
  - `OpenTaiko.Wasm/wwwroot/main.js`: フレームごとの計測ログ `[frame] #fc stage=... dt=...ms` を追加。
- **ビルド確認**: `dotnet publish -c Release -m:1 -o /tmp/ot-pub` → `EXIT=0`
- **実機ブラウザ検証（Playwright + Headless Chrome + SwiftShader WebGL2）**:
  - `elapsed=11.6s stopped=true lastFc=2 lastStage=StartUp`
  - `webglErrors=0`（256件以上 → **0件**）
  - `pageErrors=0`
  - `[WebAudio] AudioContext initialized (state=running, sampleRate=44100)`
  - スクリーンショット: `docs/screenshots/01_StartUp.png`（40,810 bytes、`MODULES ... transition ai_link (load) (1/136)` 実画面確認済み）

## Checkpoint 9–11 (Foundation): Tiered Asset Streaming, LoadTexture Fix & Full Web Audio Bridge
- **Asset Streaming (Checkpoint 10)**: Upgraded `OpenTaiko.Wasm/wwwroot/main.js` with `createAssetStreamer` (Tier 1 boot-critical + `5_Game` top-level PNGs 0.8 MB + `Songs` charts/meta 2.1 MB; Tier 2 non-blocking background streaming for `Songs/` audio + `3_SongSelect/` + `5_Game/` subdirs; Tier 3 on-demand `ensureFile`/`ensurePrefix`, retries, deduplication, `window.__opentaikoAssets.getStats()`).
- **Root Cause Fixed**: Including `Graphics/5_Game/*.png` (`Notes_Arm.png`, `SENotes.png`, `Bar.png`, `Bar_Branch.png`, `Judge_Meter.png`, etc.) in Tier 1 resolves the `NullReferenceException` in `TextureLoader.LoadTexture()` at `Init_Game_Notes_Arm_Configs`.
- **Web Audio Bridge (Checkpoint 11)**: Upgraded `OpenTaiko.Wasm/wwwroot/js/web-audio.js` with decoded `AudioBuffer` caching, multi-voice mixing, `playSound`, `stopVoice`, `pauseVoice`, `resumeVoice`, `setVoiceVolume`, `getVoicePositionSec`, `getSoundDurationMs`, `disposeSound`, `getStats`, and automatic user-gesture `AudioContext.resume()` unlock (`pointerdown`, `touchstart`, `keydown`).
- **Verification**: Captured `docs/screenshots/02_language_select.png` and `docs/screenshots/03_after_language.png` via headless Chromium + Playwright.
