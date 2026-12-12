# 1.1 (3) ローカルリリース検証 — 2026-12-12

## 対象と保護

- `origin/work` の `5c8a135` を取得。mainは変更・マージしていない。
- 作業前の `doparika.xcodeproj/project.pbxproj` の変更は、stash `96050acb795cdecac5e66eb46b874578df0ffc47`（`Codex release 1.1: preserve local project settings before work checkout`） に保管。未追跡の画像・モデルは残した。
- Xcode 27.2 (27B52)、GoogleMobileAds 13.11.0、GoogleUserMessagingPlatform 3.1.0。Package.resolvedの変更なし。
- 署名チーム、広告ID、Bundle ID、SwiftDataスキーマは維持。ホーム画面のアプリ表示名を「ドパリカ！」に設定。

## 修正

- `QuizEngine` の不変定数を `nonisolated` とし、初期値・デフォルト引数から参照した際のActor分離警告を解消。
- AdMobのコールバックからMainActorのTaskへ移る際、弱参照を明示して並行処理のキャプチャ警告を解消。広告ユニット・頻度・同意フローは変更なし。
- iPhone SEの通常文字サイズで図表の下の回答ボタンが画面外へ押し出される問題を修正。小型画面は問題文・図表をスクロールし、2つの回答を固定。アクセシビリティ文字サイズでは従来の全文スクロールを維持。
- 宇宙問題を全件回答するテストは問題数増加によりLv.61を超えるため、検証対象の宇宙を明示して補充出題を検証。
- 起動引数で指定した設定の `NO` が文字列のため無視される問題を修正。保存済み設定の優先順位と旧ミュート設定の引き継ぎを維持し、引数を外すと元の設定に戻ることをテスト。
- 使用済みBuild 2との衝突を避け、Buildを3に変更。
- 撮影と新機能の導線を再現する `ReleasePreparationUITests` を追加。

## 検証

- 依存解決、Debugのbuild-for-testing、実機向けRelease Archive成功。
- SwiftのActor分離・並行処理の警告は修正後のビルドで解消。AppIntents未使用によるメタデータ抽出スキップのツール警告のみ。
- `python3 tools/build_practice.py`、`python3 tools/test_practice.py -v`：3件合格。地球1,151／宇宙402／深海452、計2,005問。
- c5f064aの全1,505問のIDと所属ステージを現行JSONと照合し、全件維持を確認。
- 背景レイアウト独立検証：1,548,780件合格（20/30セクション、2x/3x）。
- `node --check docs/quiz.js` 成功。
- XCTest単体139件合格（保存・時計・一時停止・広告頻度・ランク・出題・実績等）。iPhone SE (3rd generation) / iOS 27.0 のレイアウト8件＋復習・撮影1件、計9件はすべて合格（0失敗）。iPhone 18 Pro / iOS 27.2 の全UI23件も0失敗で合格。単体の最終合格は別実行の139件（下記参照）。

## 更新時の学習記録

専用の新規シミュレータ `DoparikaUpgrade-20261212` に旧コード `c5f064a` をビルド・インストールし、デバッグ引数で15,000XP・9プレイ・20問の履歴を作成。テスト専用ストアの1問を誤答履歴のフィクスチャ（3回回答、正解1、不正解2、最終不正解、Lv.43と日時あり）に設定した。
アンインストールせず新版を上書きし、起動・終了後にデータベースを比較。累積XP、完了回数、全20問のID、回答回数、正解数、不正解数、最終正誤、回答日時・誤答日時がすべて一致。15,000XPはLv.43に相当する。既存の実ユーザー端末のデータは操作していない。
保存スキーマは旧コードと同一。
これはリポジトリの旧コードからの更新検証であり、App Store配信済みバイナリそのものからの実機更新検証ではない。

## App Store Connectの実画面照合

2026-12-12 JSTに読み取り確認。登録内容の保存・アップロード・審査送信はしていない。

- Apple ID: 6826456430。Bundle ID `com.fumiakimogi.doparika` は一致。
- 1.0は「配信準備完了」、1.1は「提出準備中」。1.1に選択できるビルド2が存在し、現在の版にはビルドが未選択。TestFlightの1.1一覧もビルド2のみ（提出準備完了）と確認。
- 日本語の登録名は `Doparika`。指示の「ドパリカ！」への変更は所有者の確認時に反映が必要。
- 価格は日本￥0.00。他の表示国も無料。Mac配信・Vision Pro配信のチェックが入っている（1.1はVision Pro非互換と表示）。今回の検証対象はiPhoneのみ。
- 登録済み原稿は `docs/release/next-ja.md` と一部差異あり。新アイコン・星の復習演出を含む最新版原稿を提出前に照合する。

## Archiveと未完了事項

- 1.1 (3)、iPhoneのみ、縦向き、既存AdMob app IDをArchive内Info.plistで照合。
- ローカルの `codesign --verify --deep --strict` で署名検証。
- App Store用exportは **秘密鍵付きのiOS Distribution証明書がない** ため失敗。既存証明書の失効・再発行や署名設定の変更は行っていない。
- 配布証明書と秘密鍵の復元、または所有者のXcode Organizerからの配布署名・Validate Appが必要。サーバ側のApp Store検証は未完了。
- mainへのマージ、App Storeへのアプリ・画像アップロード、審査送信は所有者の最終確認後。

## ローカル成果物

最終ログ・xcresult・Archiveは `build/release-20261212/` に保管（Git管理外）。提出原稿は `docs/release/next-ja.md`、新画像は `store/screenshots/1.1/`。

## テスト結果の読み方

通常端末の全テスト実行中、新設した設定テストがプロセス共通のNSArgumentDomainを書き換え、テスト自身と後続の設定テストに3件のアサーション失敗を発生させた。テストを専用UserDefaultsスイートの文字列値で行う形に直して、単体テスト全139件を再実行し、0失敗で合格。アプリ本体の設定読み込みは変更せず、以後のUIテストは同じ製品コードで継続した。
別シミュレータの単体テストは一度、テストホスト接続前にsignal killで起動失敗したため、UIテストが終わった小型端末で再実行して合格。最終的な単体の根拠は `build/release-20261212/unit-tests.xcresult` と `unit-summary.json`。


## 提出画像と最終結果

- `store/screenshots/1.1/medium/`：1206×2622、10枚。
- `store/screenshots/1.1/large/`：1320×2868、10枚。
- 全20枚でPNGの寸法と透過チャンネルがないことを確認。新アイコンの1024×1024画像も目視確認し、変更していない。
- 通常サイズのUI23件、小型UI9件、修正後の単体139件がそれぞれ全件合格。
- 通常サイズの長時間UI実行には中断を挟んだ長い経過時間とspindump添付がある。XCTestのケース結果は全23件合格だが、連続操作時の所要時間・性能の測定値としては使用しない。
- 最終Archive：`build/release-20261212/Release-1.1-3.xcarchive`。Info.plistと本番広告ID、デバッグ引数キーがReleaseバイナリにないことを確認済み。
- 原稿、App Storeの登録名、配布署名を所有者が最終確認してからアップロード・審査へ進む。
