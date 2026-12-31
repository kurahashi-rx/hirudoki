# 管理者のログイン・ログアウト（A1）

課題の 1-0・4章（管理者）に従う。食い違いがあれば `docs/requirements/` が優先（CLAUDE.md）。

| マイルストーン | 範囲 |
|---|---|
| M1 | この仕様書の全部 |

## 仕様

- 目的：管理者だけが管理画面（`/admin` 配下）を使えるようにする
- 範囲：管理者テーブル、ログイン画面、ログアウト、管理画面の入口でのログイン確認、シードでの管理者の作成
- 範囲外：管理者を画面から作る・編集する機能（課題 1-0 で作らないと決まっている）、パスワードリセット（通知が対象外のため。ADR-0003）
- 関係する ADR：0003（has_secure_password）、0005（スマホ幅の1レイアウト）

### 管理者のデータ（課題 4章の設計どおり）

| 項目 | 列名 | 型 | 制約 | 備考 |
|---|---|---|---|---|
| 氏名 | `name` | string | NOT NULL | 50文字まで |
| メールアドレス | `email` | string | NOT NULL、一意 | 前後の空白を除き、小文字にそろえて保存する |
| パスワード | `password_digest` | string | NOT NULL | bcrypt でハッシュ化して保存。8文字以上（72バイトまで） |
| 作成日時・更新日時 | `created_at`・`updated_at` | timestamptz | NOT NULL | 課題 4章「すべてのテーブルに作成日時・更新日時」。マイグレーションの `t.timestamps`（ADR-0014 で timestamptz） |

### 業務ルール

| # | ルール | 根拠 |
|---|---|---|
| R1 | 管理者は画面から作らない。シードで用意する | 課題 1-0 |
| R2 | メールアドレスは一意。大文字小文字だけが違うものも同じとみなす | 課題 4章。受験者の判断（下の「判断」の J2） |
| R3 | ログインしていないと、`/admin` 配下の画面（ログイン画面を除く）は使えない。開こうとするとログイン画面に移り、「ログインしてください」と出る | 受験者の判断（J1） |
| R4 | ログインに失敗したら「メールアドレスまたはパスワードが違います」とだけ出し、どちらが違うかは出さない。入力したメールアドレスは残し、パスワードは消す | 受験者の判断（J3） |
| R5 | 同じ接続元からのログインの試行は、3分に10回まで。超えたら「しばらくしてからもう一度お試しください」と出す | 受験者の判断（J3） |
| R6 | ログインしたら弁当一覧（`/admin/bentos`）に移り、「ログインしました」と出す | M1 では管理トップの画面を作らない |
| R7 | ログイン済みでログイン画面を開いたら、弁当一覧に移る | 二重ログインを避ける |
| R8 | ログアウトしたらログイン画面に移り、「ログアウトしました」と出す。そのあと `/admin/bentos` を開くとログイン画面に戻される | |
| R9 | ログイン中に管理者のレコードが消えていたら、未ログインとして扱う | |

### 境目の値

| 項目 | 通る | 弾かれる |
|---|---|---|
| パスワード（シードやモデルで作るとき） | 8文字、72バイト | 7文字、73バイト、空 |
| メールアドレス | `admin@example.com`、`  Admin@Example.COM `（`admin@example.com` として保存） | 空、`admin`、`admin@`、既存と大文字小文字だけ違うもの |
| 氏名 | 1文字、50文字 | 空、51文字 |
| ログインの試行 | 3分以内の10回目 | 3分以内の11回目 |

### 画面

画面はスマホ幅の1レイアウト（`max-w-md mx-auto`、ADR-0005）。管理画面も同じ幅。

#### ログイン画面 `/admin/login`

上から順に：
1. 見出し「管理者ログイン」
2. メッセージ（「ログインしてください」「ログアウトしました」、失敗時のエラー）
3. メールアドレス（`type="email"`、`autocomplete="username"`）
4. パスワード（`type="password"`、`autocomplete="current-password"`）
5. 「ログインする」ボタン（全幅・黒）

利用者のログイン画面（M2）とは分ける（受験者の判断 J4）。

#### 管理画面の共通ヘッダー（ログイン後のすべての管理画面）

- 中央に画面の見出し、右に「管理者」のタグと「ログアウト」ボタン（ワイヤフレームの右上の「管理者」の位置）
- ログアウトは `DELETE` のフォーム（`button_to`）。リンクの GET では行わない

### 受験者の判断（ADR 候補）

| # | 判断 | 選んだ案 | 選ばなかった案 |
|---|---|---|---|
| J1 | 管理画面の守り方 | `Admin::BaseController` の `before_action` でログインを確認し、管理画面のコントローラーはすべてこれを継承する | コントローラーごとに `before_action` を書く（書き忘れると守られない） |
| J2 | メールの大文字小文字 | 小文字にそろえて保存する（`normalizes`）。規格上 `@` の前は区別してもよいが、実際に区別するサービスはほぼない | そのまま保存する（`Taro@` で作ると `taro@` でログインできない） |
| J3 | ログイン失敗の扱い | 共通の文言だけ出す。Rails 8 標準の `rate_limit` で試行回数を絞る | どちらが違うか出す（登録済みのメールを調べられる）。rack-attack などの gem（M1 には大きい） |
| J4 | ログイン画面を利用者と分けるか | 分ける。テーブルが別で、利用者向けサービスでは管理者の入口を見せないのが普通 | 共通の画面で、種別を選ぶ・自動で判別する（処理が込み入り、利用者に管理者の存在が見える） |
| J5 | 管理者のパスワードをどこに置くか | `db/seeds.rb` に直接書く。提出時に README で評価担当者へ渡すテスト用の値で、秘密ではない | Rails credentials から読む（秘密ではない値に手間をかけることになる） |
| J6 | 検証メッセージの日本語化 | `rails-i18n` の gem を入れ、項目名だけ `ja.yml` に書く | 使うメッセージだけ `ja.yml` に自分で書く（gem は増えないが、メッセージが増えるたびに足す手間がかかる） |

## 設計

| 対象 | 内容 | 理由 |
|---|---|---|
| `Gemfile` | `bcrypt` のコメントアウトを外す。`rails-i18n` を足す | `bcrypt` は ADR-0003 の `has_secure_password` が使う。`rails-i18n` は Rails 標準の検証メッセージ・日付・数値の書式の日本語訳（受験者の判断 J6） |
| `config/application.rb` | `config.i18n.default_locale = :ja` | 検証のメッセージと画面を日本語にする。M1 で最初に作る機能なのでここで入れる |
| `config/locales/ja.yml`（新規） | 管理者のモデル名・属性名（`activerecord.models.admin`、`activerecord.attributes.admin.*`）と、画面の文言 | gem の訳は標準のメッセージだけなので、項目名はアプリ側で書く |
| `admins` テーブル（新規） | 上の表のとおり。`email` に一意インデックス | DB でも一意を守る（アプリの検証だけでは、同時に登録されたときにすり抜ける） |
| `Admin` モデル | `has_secure_password`。`normalizes :email, with: ->(email) { email.strip.downcase }`。`name` の存在と50文字まで、`email` の存在・形式（`URI::MailTo::EMAIL_REGEXP`）・一意、`password` の8文字以上（`allow_nil: true`。更新でパスワードを変えないときは確かめない） | ルールをモデルに集める。`normalizes` は `find_by` などの検索にも効くので、ログイン時に小文字にする処理を別に書かずに済む |
| `config/routes.rb` | `namespace :admin` の中に `get "login" => "sessions#new"`、`post "login" => "sessions#create"`、`delete "logout" => "sessions#destroy"` | URL を `/admin/login` にそろえる |
| `Admin::SessionsController`（新規） | `ApplicationController` を継承する（ログイン画面は守らない）。`new`・`create`・`destroy`。`create` は `Admin.authenticate_by(email:, password:)` で確かめ、成功したら `reset_session` してから `session[:admin_id]` を入れる。失敗したら `render :new, status: :unprocessable_entity`。`rate_limit to: 10, within: 3.minutes, only: :create` | `authenticate_by` は、メールが無いときもパスワードの照合と同じだけ時間をかけるので、応答時間の差から登録済みのメールを推測されにくい（Rails 7.1 から）。`reset_session` はセッション固定攻撃の対策（ADR-0003） |
| `Admin::BaseController`（新規） | `before_action :require_admin`、`helper_method :current_admin`。`current_admin` は `Admin.find_by(id: session[:admin_id])` をメモ化。`nil` ならログイン画面へ。`layout "admin"` | R3・R9。`find` ではなく `find_by` にして、消えた管理者でも例外にしない |
| `app/views/layouts/admin.html.erb`（新規） | `application` と同じ骨組みに、共通ヘッダー（見出し・「管理者」タグ・ログアウトボタン）を足す | ログイン後の画面だけにヘッダーを出す |
| `app/views/admin/sessions/new.html.erb`（新規） | 上の「ログイン画面」のとおり | |
| フラッシュの表示 | `app/views/shared/_flash.html.erb` にまとめ、両方のレイアウトから呼ぶ | ADR-0005（見た目をパーシャルでそろえる） |
| `db/seeds.rb` | `Admin.find_or_create_by!(email: "admin@example.com") { _1.name = "管理者"; _1.password = "<テスト用の値>" }` | 何度流しても1件のまま（Rails が生成した `db/seeds.rb` 冒頭の「何度実行しても同じ結果になるように」という注意書きに合わせる）。値は提出時に README に書く |
| `docs/architecture.md` | 「決めたが、まだ入っていないもの」から bcrypt を消す。Gemfile に rails-i18n が入ったことと、`/admin` 配下はログインが必要なことを書く | CLAUDE.md（構成を変えたら同じコミットで直す） |
| 本番へのシード | 初回だけ `bin/kamal app exec "bin/rails db:seed"` を手で流す | 本番 DB は M0 で作成済みなので、起動時の `db:prepare` ではシードは流れない（DB を新しく作るときだけ流れる） |

## テスト観点

| 種類 | ファイル | ケース |
|---|---|---|
| モデルスペック | `spec/models/admin_spec.rb` | 必須項目（氏名・メール・パスワード）／氏名の50文字と51文字／メールの形式（通る・弾かれる）／メールが前後の空白を除き小文字で保存される／大文字小文字だけ違うメールは重複で無効／パスワードの7文字・8文字・72バイト・73バイト／更新でパスワードを渡さないときは確かめない／`authenticate_by` が大文字のメールでも見つける |
| リクエストスペック | `spec/requests/admin/sessions_spec.rb` | 正しいメール・パスワードでログイン後 `/admin/bentos` へ／ログイン前後でセッション ID が変わる（`reset_session`）／パスワード違い・未登録のメールで 422 と共通の文言／ログイン済みで `GET /admin/login` は弁当一覧へ／ログアウト後に `/admin/bentos` を開くとログイン画面へ／ログイン中に管理者のレコードを消すと `/admin/bentos` でログイン画面へ（R9）／10回目の試行は通常どおり処理され、11回目は 429 で弾かれる（テスト環境のキャッシュは何も数えない `null_store` で、`rate_limit` は読み込み時にストアを固定するので `Rails.cache` の差し替えは効かない。このケースだけ、固定されたストアの `increment` を `MemoryStore` に任せる。ADR-0018） |
| リクエストスペック | `spec/requests/admin/bentos_spec.rb`（弁当の仕様書と共有） | 未ログインで `GET /admin/bentos`・`GET /admin/bentos/new`・`POST /admin/bentos` がログイン画面へ（`POST` では弁当が増えない） |
| システムスペック | `spec/system/admin/sessions_spec.rb` | ログイン画面で入力 → 弁当一覧に「ログインしました」とヘッダーの「ログアウト」／失敗するとメールが残り文言が出る／ログアウトでログイン画面に「ログアウトしました」 |
| FactoryBot | `spec/factories/admins.rb` | 連番のメール（`sequence`）、8文字以上のパスワード |
| ヘルパー | `spec/support/admin_login_helper.rb` | リクエストスペック・システムスペックで「ログイン済み」にするメソッド（例：`sign_in_as_admin(admin)`）。弁当のスペックでも使う |

## 実装の分け方（M1 全体。bento.md と共通）

Claude Code には1回に1つずつ頼む（[進め方](../development-flow.md)の STEP2）。どの段階でもアプリが起動し、テストが通る単位にする（CLAUDE.md のコミットの単位）。ログイン後の行き先が弁当一覧なので、ログインと弁当一覧は同じ段階で作る。

| 段階 | 内容 | 仕様書 |
|---|---|---|
| 1 | gem と日本語化：`bcrypt`・`rails-i18n`、`default_locale = :ja`、`ja.yml` の土台 | admin-auth |
| 2 | `admins` テーブルと `Admin` モデル、モデルスペック、ファクトリー | admin-auth |
| 3 | `bentos` テーブルと `Bento` モデル、`ja.yml` の弁当の項目名とタイプの表示名、モデルスペック、ファクトリー | bento |
| 4 | ログイン・ログアウト、`Admin::BaseController`、管理画面のレイアウトとヘッダー、弁当一覧。リクエストスペック・システムスペック、ログイン済みにするヘルパー | 両方 |
| 5 | 弁当の登録フォーム（`new`・`create`・`_form`・エラー表示のパーシャル）、リクエストスペック・システムスペック | bento |
| 6 | シード（管理者1件・弁当5件）と `docs/architecture.md` の更新 | 両方 |

`docs/architecture.md` は、構成を変えた段階のコミットと一緒に更新する（CLAUDE.md のルール）。段階6でまとめて直すのは、段階ごとの更新で漏れた分の確認に使う。

## この仕様で決めていないこと

- ADR-0003 の「利用者と管理者の共通部分は concern に」：M2 で利用者のログインを作るときに切り出す
- テスト用の管理者のメールアドレスとパスワードの値（README に書くもの）
- 一定時間操作がなければログアウトする仕組み：入れない（ブラウザを閉じるまで有効な、Rails 標準のセッションのまま）
