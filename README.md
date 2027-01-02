# ドパリカ!

問題で世界をうごかす理科クイズ iOS アプリ (Swift / SwiftUI / SwiftData)。
元ネタ: [rikarikastudy](https://github.com/Ben-Kei-create/rikarikastudy)

## 構成
- `doparika/Models` — Question (JSON) / SwiftData モデル
- `doparika/Services` — QuizEngine, QuestionSelector(復習ミックス), LevelCalculator, WorldMotionController, CollectionService ほか
- `doparika/Views` — Home / Quiz / Result / Collection、画像優先・コード描画フォールバックの地層背景 (`WorldBackgroundView`)
- `doparika/Resources/questions_mountain.json` — 山ステージ問題 (ID は一度発行したら不変)
- `tools/build_questions.py` — rikarikastudy の choice4 問題を 2 択に変換 (既存ファイルがあると再生成を拒否)

## 対応端末・Bundle ID

- **iPhone縦画面・iPad縦横画面対応**（`TARGETED_DEVICE_FAMILY = 1,2`）。iPadの特訓・通常プレイ画面は読みやすい最大幅を設け、背景は画面サイズに追従します。
- Bundle ID は `com.fumiakimogi.doparika`。開発初期の `devplaceholder.*.doparika` から変更したため、旧ビルドの保存データ（XP・解放履歴）は引き継がれない。開発用データなので移行はしない（リリース前の仕様）。

## 地球ステージ
Lv.1〜30 / 地球ステージ / 2択 / 制限時間15秒 / 正解 +20XP

- **1回のプレイ**: Lv.1〜20は10問、Lv.21〜30は20問。
- **背景の動き**: 必ず `earth_001` の最上部（地表）から始まる。正解するたびに次の画像の最上部へ潜り、全問正解なら最後の画像（10問なら `earth_010`、20問なら `earth_020`）の最下部に着いてリザルトへ。考え中は地表側へ震えながらゆっくり戻り、不正解・時間切れでも地表側へ落ちる（位置はその問題の分だけ戻るだけで、次の問題で元の位置へ引き戻さない）。
- 毎回プレイ開始時は地表から。再挑戦時は前回の位置から地表へ上がってから始まる。

## 背景Assetの差し替え

- `home_bg`、`earth_001`〜`earth_020`（JPEG、667×2000相当・縦横比1:3）、`AppIcon` の名前を維持する。
- 地球ステージの素材は縦横比1:3。**1セクションの高さは画面幅の3倍**（`WorldMotionController.sectionAspect`）で、画像の上下端はクロップされず継ぎ目が保たれる。左右は中央基準のAspect Fillで、極端な縦横比の画像では左右がクロップされる。
- Asset内の画像だけを交換すればよく、Swiftコードやセクション位置の変更は不要。解像度やAssetのscale指定が変わってもセクションの高さは変わらない。
- 画面に交差するセクションだけを描画する。隣接セクションは高さの12%（`overlapFraction`）だけ重ね、重なり部分を smoothstep でクロスフェードして継ぎ目を見せない。重なり部分では二つの絵が溶け合うため、境界付近の化石などが薄く二重に見えることがある（素材側で境界付近を無地寄りにすると改善）。
- `home_bg` が欠けた場合は地層背景へ、各 `earth_XXX` が欠けた場合はその区間だけコード描画へ戻る。
- ロゴ、正誤・満点演出、3ステージのタイトル素材は導入済み。AppIconは青い背景に虹色のフラスコ、若葉、稲妻、結晶、磁石を配した1024×1024の不透明PNG。

## 宇宙・深海ステージ

- **配信するステージ**は `FeatureFlags.shippedStages`（`doparika/Models/StageConfig.swift`）の1か所で決まる。1.1（ビルド2）は **地球＋宇宙＋深海**（Lv.1〜100）を配信する。レベル上限・ステージ選択・コレクションのタブがこの一覧に追従する。
- デバッグビルドでは起動引数 `-debugStages YES`（全ステージ）、`-debugXP 15000`（Lv.43）、`-debugFigureFirst YES`（図つきの問題を先頭に）で確認できる。
- ステージ差分は `Stage.config`（画像の接頭辞・枚数・向き・Lv範囲・BGM）に集約。宇宙は **上昇**（`space_001` の下端＝地表から始まり、正解で上へ）、深海は地球と同じ **潜行**（`sea_001`〜`sea_030`）。
- Lv.31で宇宙、Lv.61で深海が解放され、その回の結果画面に案内を出す。以降は、ホームのステージ一覧から選べる。以前のステージのプレイは獲得XP×0.5。
- 問題は `questions_mountain.json` / `questions_sky.json` / `questions_sea.json`。IDは全ステージで通し番号（一意）。追加は `tools/import_questions_txt.py FILE.txt --stage sky|sea`（元データは `tools/question_sources/`）。
- **図・表・グラフつきの問題**は `図表:` に1行のJSONを書く（`docs/QUESTION_FORMAT.md`）。図は `ocean_zones` `trench` `ridge` `food_chain` `water_pressure`（深海）、`moon_phases` `earth_orbit`（宇宙）。
- **問題が足りないとき**: 宇宙の問題が尽きても、1回の中で宇宙の問題が**少なくとも7割**（20問なら14問）になるよう、宇宙の古い問題の復習で保ち、残りを地球の未回答の問題で補う（`QuestionSelector.minStageShare`）。
- **データの異常**: 宇宙・深海のファイルが欠けている、壊れている、宇宙が20問・深海が30問に満たない場合は、そのステージだけが止まり（ホームでは「準備中」）、プレイヤーは遊べる最後のステージに留まる。地球のデータの異常は、アプリ全体のエラー。
- **解放の導線**: Lv.31・Lv.61に届いた回の結果画面に、次ステージへ進むボタンを出す（旧ステージの再挑戦はその下）。ホームの見出しは、選んだステージに合わせて変わる。
- 現在の問題数: 計2,005問。地球1,151（表付き20） / 宇宙402（図表付き136）/ 深海452（図表付き262）。Lv.31→60は各200XP、合計5,800XP（通常290正解）。深海はLv.60→61も含めて各200XP。Lv.61→100は7,800XP（通常390正解）。累積XPと地球の到達条件は維持する。
- 1回の問題数: 地球 Lv.1-20=10 / 21+=20、宇宙=20、深海=20（Lv.81+は30）。
- 深海専用BGMは未制作（暫定でホームBGM）。

## 問題データ

- `tools/build_questions.py` — 初回生成（既存ファイルがあると拒否）。
- `tools/fetch_supabase.py` — rikarikastudy の Supabase から2択化できる問題を **追記のみ** で取り込む（既存IDは不変、`--dry-run` あり）。`.env` に `SUPABASE_URL` / `SUPABASE_KEY`（Publishable key）を置く。`.env` はコミットしない。
- 地球の表を読む問題（`01506`〜`01525`）は4分野各5問（`tools/question_sources/earth_tables.txt`）。
- コレクションではステージごとに「すべて」「回答済み」「前回不正解」を選べます。解説を読んでも履歴は変わらず、次に正解すると「前回不正解」から外れます。集計グラフは全ステージの累計です。
- 追加の480問（`01526`〜`02005`）は用語を比べる120組240問と、20の関係式で求める量と数値を変えた計算240問。原稿は `tools/question_sources/contrasts.tsv` と `tools/build_practice.py`。配信済みIDを保つため、行や式の順番は固定する。新問を選ぶときは同じ `practiceGroup` の問題を後回しにする。

## 紹介サイトと体験クイズ

`docs/index.html` は地球・宇宙・深海のどこからでも始められる3問の体験版。時間制限と記録保存はなく、誤答だけを一度解き直せる。`docs/quiz.js` の体験問題はアプリの00018・00960・00998を使用。内容を変更するときは該当IDと照合する。ローカルでは `python3 -m http.server 3000 --bind 127.0.0.1 --directory docs` で確認できる。

## 復習と実績

- プレイ開始時に前回不正解だった問題に正解すると星が表示される。結果画面では今回解き直せた問題数を表示する。追加XPや専用の保存項目はない。

- 通常の復習は最大3割。回答が3回以上あり、直近で間違えたままの問題がある分野のうち、出題候補内で累計正答率が最も低い分野を優先する。復習枠の半分（端数切り上げ）までを先に選び、残りは前レベルの誤答、誤答回数、最終回答の古さの順で選ぶ。未回答が足りないときは既出問題でも補う。
- 結果画面の「復習」では誤答と時間切れの問題を解答順に確認できる。解説の閲覧ではXP、正誤の記録、プレイ数は変わらない。
- ホーム左上のトロフィーから実績を確認できる。初完走、4分野で各1問以上正解、異なる100問に回答、累計500正解を既存の端末内記録から判定する。新たに獲得した実績を結果画面に表示する。進捗のリセットで実績も消える。

## 検証

### 問題データ（Python 3.12、標準ライブラリ）

```sh
python3 tools/build_practice.py
python3 tools/test_practice.py -v
```

最初のコマンドは原稿と収録データを照合する。次のコマンドは全問の形式と重複、比較問題の組、計算問題の両選択肢を検証する。計算の検証は問題文から数値を読み取り、正解だけが式を満たすか調べる。用語の意味や解説の科学的正確さは別途確認する。

### 自動テスト（XCTest）

```sh
xcodebuild -project doparika.xcodeproj -scheme doparika -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
```

`doparikaTests`: 背景モーション（境界・回転・ドリフト上限）、回答期限・一時停止・問題切替の時計、再挑戦の位置継承、保存（XP・解放・誤答）、出題（10〜30問・分野別の復習混合）、実績、問題データ。

### 背景レイアウトの独立チェック

```sh
xcrun swiftc -parse-as-library doparika/Views/WorldSectionLayout.swift tools/check_background_layout.swift -o /tmp/doparika-background-checks
/tmp/doparika-background-checks
```

今回の確認は `docs/qa/full-release-20261101.md`、過去時点の記録は `docs/qa/asset-readiness.md` を参照。

2026年11月29日、ユーザーからApp Storeへの申請完了の報告を受領。承認・配信開始および審査対象のバージョン／ビルド番号は未照合。準備資料は `docs/release/1.1-ja.md`。

## 宇宙追加問題と更新時の表示

- 追加40問（`01156`〜`01195`）の作問元: `tools/question_sources/space_figures_20261029.txt`。出典と模擬データの区別は同名の `.sources.json`。既存ID・問題は変更しない。
- 2026-10-30追加100問: 宇宙72問（`01196`〜`01267`）・深海28問（`01268`〜`01295`）。作問元は `space_expansion_20261030.txt` / `sea_expansion_20261030.txt`、出典は同名の `.sources.json`。すべて図表付き。模式値は実測値と区別する。深海は公開せず、問題データだけを追加。
- 続く深海210問（`01296`〜`01505`）で深海は計300問に到達。原稿・出典は `sea_completion_20261030.txt` / `.sources.json`。35テーマの図表を使用。追加時点では非公開だったが、1.1では深海も公開する。検証内容は `docs/qa/sea-completion-20261101.md`。
- 深海公開時の案内は、宇宙の案内の既読とは別に管理し、既存の進捗があった人だけに一度表示。新規プレイヤーと進捗初期化後には表示しない。
- Lv.60（宇宙）・Lv.100（深海）に到達した未受取のクリア祝福は、途中離脱・再起動後も次の結果画面で受け取れる。
- 通常文字ではコレクション下部に回答グラフを表示。アクセシビリティ用の文字サイズでは「回答の集計を見る」から、件数と割合のスクロール表示を開く。

## 次期アップデート：分野別特訓・入試ミニ模試

ホームの「分野別特訓・模試」から、物理・化学・生物・地学の無制限時間10問練習、または4分野から均等に出題する最大20問・15分のミニ模試へ。誤答・未回答の解説と分野別正答数を結果で確認できます。特訓と模試は独立した学習モードで、XP・ステージ開放・通常プレイ記録には一切反映しません。模試は大問1の練習であって本番の採点・形式を完全に再現するものではありません。iPad実機・App Store提出は未実施。

特訓・ミニ模試の結果に「まちがい・未回答を再挑戦」を追加。誤答と未回答だけを時間制限なしで解き直し、解説をその場で確認できます。全問正解するまで誤答だけを繰り返せます。XPや通常の学習記録への反映はありません。

## 問題別の参考イラスト

追加する画像は `doparika/Assets.xcassets/question_<ID>.imageset/image.jpg`（または image.png）と Contents.json に配置し、`doparika/Resources/question_artwork.json` に {"id":"00002","accessibilityDescription":"図の内容を答えを明かさず説明"} の形式で登録する。既存の問題IDや正答、図表は変更しない。既存figureがある問題はネイティブ図表を優先し画像の追加対象としない。画像がない／読み込みに失敗した問題は元のテキスト表示に戻る。通常プレイ・特訓・模試・再挑戦・解説は共通表示、タップで拡大できる（制限時間は進行する）。

画像とメタデータは同じコミットで追加し、`python3 tools/validate_question_artwork.py` でID・説明文・素材名・ファイル有無・図表競合を検証する。科学的正確性と正答を明かさない構図・説明は必ず目視確認する。
