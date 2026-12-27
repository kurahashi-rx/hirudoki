# 配達エリアの管理（A3）：設計

仕様は [spec.md](spec.md)、テスト観点は [tests.md](tests.md)。今回の範囲は M2（一覧・登録・シード・ヘッダーのメニュー）。

## テーブル

`delivery_areas`（新規）。課題 4章の表にあるテーブルなので、README への理由の記載は要らない。

| 列名 | 型 | 制約 | 課題 4章の項目 |
|---|---|---|---|
| `name` | string | NOT NULL | エリア名 |
| `postal_code` | string | NOT NULL、一意インデックス、CHECK（半角数字7桁） | 郵便番号 |
| `active` | boolean | NOT NULL、既定 true | 有効フラグ |
| `created_at`・`updated_at` | timestamptz | NOT NULL | 作成日時・更新日時（`t.timestamps`） |

CHECK 制約は `postal_code ~ '^[0-9]{7}$'`。

## 作るもの

### モデル

| 対象 | 内容 | 理由 | ルール |
|---|---|---|---|
| `DeliveryArea` の `normalizes :postal_code` | 全角の数字を半角にし、ハイフンと似た記号、前後の空白（全角の空白も）を取り除く（対象の記号は R3） | どの画面やシードから保存しても同じ形になるように、モデルに置く。`find_by` の引数にも効く | R3 |
| `DeliveryArea` の検証 | `name`：必須、50文字まで。`postal_code`：必須、7桁の数字、一意（形式と一意は `allow_blank`）。`active`：`inclusion: { in: [true, false] }` | 入力のエラーはモデルで作る（ADR-0015）。空のときのエラーは1件にする | R2〜R4、入力項目 |
| `scope :ordered` | `order(:postal_code)`。一意なので、同順のときの決まりは要らない | 並び順をモデルの1か所で決める（`Bento` と同じ） | R6 |
| `DeliveryArea#postal_code_text` | `〒150-0041` の形にする | 郵便番号の見せ方は、注文や配達リストでも使う。`Bento#bento_type_text` と同じ置き方 | J2 |

### コントローラー・ルーティング

| 対象 | 内容 | 理由 | ルール |
|---|---|---|---|
| `config/routes.rb` | `namespace :admin` に `resources :delivery_areas, only: %i[index new create]` | M3 で `only` を広げる | R1、R5 |
| `Admin::DeliveryAreasController` | `index`・`new`・`create`。許可するのは `name`・`postal_code`・`active`。失敗したら 422 で `new` を出し直す | `Admin::BaseController` を継承するだけでログインが必要になる（ADR-0019）。`Admin::BentosController` と同じ形 | R1、R5、R7 |

### 画面・文言

| 対象 | 内容 | 理由 | ルール |
|---|---|---|---|
| `admin/delivery_areas/{index,new,_form,_delivery_area}` | 弁当の画面と同じ形。`_form` は M3 の編集でも使う。共通パーシャル（タグ、エラー、ボタン）を使う | 見た目と書き方をそろえる（ADR-0005） | R1、R5、J2 |
| `shared/_admin_menu`（新規）と `layouts/admin` | `<details>` の中に `nav`。ヘッダーの左の列に置き、ヘッダーの下に重ねて開く。今いる機能は `aria-current`（一覧は `page`、ほかの画面は `true`）で示し、太字と左の線にする | 全管理画面に出すのでレイアウトから呼ぶ。ログイン画面はこのレイアウトを使わないので出ない | R8、J5 |
| `menu_controller.js`（Stimulus） | Turbo が画面を保存する前（`turbo:before-cache`）にメニューを閉じる | ブラウザの「戻る」で、開いたままの画面が出ないようにする（J8） | R8 |
| `config/locales/ja.yml` | モデル名、項目名、画面とメニューの文言、郵便番号の形式のエラー「郵便番号は7桁の数字で入力してください」 | 文言を1か所に集める | R1〜R3 |

### そのほか（gem・シード・資料など）

| 対象 | 内容 | 理由 | ルール |
|---|---|---|---|
| `db/seeds.rb` | 3件：渋谷区神南 `1500041`、渋谷区宇田川町 `1500042`、港区南青山 `1070062`（無効）。`find_or_create_by!(postal_code:)` | 課題 5章のシード。無効の見え方も本番で確かめられる。一意な郵便番号で探せば何度流しても増えない | 範囲（M2） |
| `docs/architecture.md` | テーブル、画面、ヘッダーのメニュー、シードの内容を書き足す | 構成が変わる | − |
| `docs/plan.md` | 郵便番号の一意制約を M2 に入れたことを反映する | J1 で計画から変えた | R2 |

本番は作成済みの DB なので、デプロイのあとに `db:seed` を手で流す（`docs/architecture.md` の「シード」）。

## 実装の分け方

| 段階 | 内容 | ルール |
|---|---|---|
| 1 | マイグレーション、`DeliveryArea`、ファクトリ、項目名の文言、シード | R2〜R4、R6 |
| 2 | ルーティング、コントローラー、一覧と登録の画面 | R1、R5〜R7 |
| 3 | ヘッダーのメニュー。スマホ幅（375px）で、ボタンを足しても見出し「配達エリアの登録」が崩れないかも見る | R8 |

`docs/architecture.md` と `docs/plan.md` は、変わる段階のコミットで直す。

## 設計の判断

| # | 判断 | 選んだ案と理由 | 選ばなかった案 |
|---|---|---|---|
| J6 | 取り除くハイフンの範囲 | R3 の5つの記号。日本語入力のままハイフンのキーを押すと `ー` などになり、見た目で違いに気づきにくい | 半角 `-` と全角 `－` だけ（ほかは「7桁の数字で」のエラーになる） |
| J7 | 郵便番号の7桁を DB でも守るか | CHECK 制約を付ける。課題 4章にある条件で、変わらない（ADR-0015） | モデルの検証だけ（検証を飛ばすと、ハイフン付きが入って一意制約をすり抜ける） |
| J8 | メニューの開閉 | `<details>`。開閉は HTML だけで動き、JS は「戻る」対策の数行で済む | Stimulus で開閉も作る（開閉の状態と `aria-expanded` を自分で持つ）。`popover`（開く位置を CSS で合わせる手間が増える） |
| J9 | 郵便番号をそろえる場所 | モデルの `normalizes`。`Admin` のメールと同じ。エラーで出し直すときは、入力した文字がそのまま残る | コントローラーでパラメーターを直す（シードやコンソールでは直らない） |
