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
