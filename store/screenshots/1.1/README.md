# 1.1 (3) スクリーンショット

最新版の画面をXCTestから直接撮影。デバッグ機能は撮影用データの準備に使用し、配布版には含まれない。画像はPNG、透過なし。

| フォルダ | 端末 | サイズ | 用途 |
| --- | --- | --- | --- |
| `medium/` | iPhone 18 Pro | 1206×2622 | 必須のDynamic Island・中サイズ |
| `large/` | iPhone 18 Pro Max | 1320×2868 | Dynamic Island・大サイズ |

各フォルダに以下の10枚を用意する。

1. `01-home.png` ホーム
2. `02-earth.png` 地球ステージ
3. `03-space.png` 宇宙ステージ
4. `04-sea.png` 深海ステージ
5. `05-figure.png` 図表問題
6. `06-combo.png` 連続正解・回答フィードバック
7. `07-result.png` 結果・ランク・実績通知
8. `08-achievements.png` 実績
9. `09-collection.png` コレクション・分野別グラフ
10. `10-review.png` 結果画面から開いた誤答の解説

再撮影は `doparikaUITests/ReleasePreparationUITests/testStoreScreenshotsAndMistakeReview` を対象端末で実行し、xcresultの `store-` で始まる添付を取り出す。

2026-12-12に[Apple公式仕様](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)を確認。Dynamic Island・中サイズが必須、1サイズにつき最大10枚。実際の選択先はApp Store Connectの画像タブで確認する。画像・アプリのアップロードは所有者確認後に行う。

旧 `store/screenshots/01-home.png` などは旧画面なので今回の提出に使わない。旧プレビュー動画も旧画面のため、利用するなら再制作が必要（プレビュー動画は任意）。
