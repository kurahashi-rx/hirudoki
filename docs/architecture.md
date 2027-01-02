# hirudoki の構成

最終更新：2027-01-02（未決事項にレビューで「後で」にしたものを追加）

「ひるどき」は、お昼のお弁当を注文できる Rails 8.1 アプリ。今の画面は献立一覧（`/menus`。`/` はログイン中ならマイページ、未ログインなら献立一覧へ移る）、注文（`/orders/new`）、利用者登録（`/signup`）、利用者のログイン（`/login`）、注文履歴を出すマイページ（`/mypage`）と注文の詳細（`/orders/:id`）、管理者のログイン（`/admin/login`）、弁当一覧（`/admin/bentos`）と登録フォーム（`/admin/bentos/new`）、弁当の詳細（`/admin/bentos/:id`）と編集（`/admin/bentos/:id/edit`）、配達エリア一覧（`/admin/delivery_areas`）と登録フォーム（`/admin/delivery_areas/new`）、編集（`/admin/delivery_areas/:id/edit`）、日別献立一覧（`/admin/daily_menus`）と登録フォーム（`/admin/daily_menus/new`）と編集（`/admin/daily_menus/:id/edit`）、注文一覧（`/admin/orders`）。テーブルは、これから作る機能の分も含めて全部作ってある（[ER 図](er.md)）。画面があるのは `admins`・`bentos`・`delivery_areas`・`daily_menus`・`users`・`orders`。`/admin` 配下は管理者の、マイページと注文は利用者のログインが必要。
この資料は「今どうなっているか」の全体図。課題の仕様（絶対条件）は `docs/requirements/`、設計判断の理由は `docs/adr/`、機能ごとの仕様は `docs/specs/` に書く。
構成を変えたら、この資料も同じコミットで直す。

## 本番の構成

https://hirudoki.kurahashi-app.com で公開している（2026-12-20 に初回デプロイ）。ADR-0008〜0013 で決めた形で、設定は `config/deploy.yml` にある。

```mermaid
flowchart LR
  browser["利用者のブラウザ"] --> proxy
  subgraph server["Lightsail のインスタンス1台"]
    proxy["kamal-proxy"] --> web["web コンテナ<br/>Thruster → Puma ＋ Rails<br/>Solid Queue も Puma の中で動く"]
    web --> db[("PostgreSQL 18 コンテナ<br/>primary・cache・queue・cable")]
    web --> storage[("ボリューム<br/>hirudoki_storage<br/>画像")]
  end
```

| 項目 | 内容 |
|---|---|
| サーバー | 東京リージョンの 2GB プラン。静的 IP、Ubuntu 24.04 LTS、Docker は Ubuntu の `docker.io`、スワップ 2GB（ADR-0010） |
| URL と HTTPS | `hirudoki.kurahashi-app.com`。Cloudflare は DNS のみで、kamal-proxy が Let's Encrypt の証明書で終端する（ADR-0011） |
| イメージ | Rails が生成した `Dockerfile` から作る |
| 日時 | Rails が作る列は `timestamptz`。PostgreSQL のタイムゾーンは `Asia/Tokyo`。Rails の接続は UTC（ADR-0014） |
| 言語 | 既定のロケールは `ja`。Rails 標準のメッセージの訳は `rails-i18n`、アプリの項目名と画面の文言は `config/locales/ja.yml`（`default_locale = :ja`） |
| DB のマイグレーション | コンテナの起動時に `bin/docker-entrypoint` が `db:prepare` を実行する |
| キャッシュ・ジョブ・WebSocket | Solid Cache・Solid Queue・Solid Cable（Rails 8 の標準）。それぞれ別の DB を使う |
| 画像 | Active Storage のディスク保存（`/rails/storage`）。確認と縮小は libvips（`ruby-vips`）。アップロードは管理画面のフォームからだけで、直接アップロードの入口は `config/routes.rb` で塞いでいる |
| 秘密情報 | `.kamal/secrets` で取り出し方を決め、環境変数で渡す。`RAILS_MASTER_KEY` と DB のパスワード（アプリには `HIRUDOKI_DATABASE_PASSWORD`、DB のコンテナには `POSTGRES_PASSWORD`）。DB のパスワードは Rails credentials の `kamal.db_password` から取り出す（ADR-0012） |
| デプロイの接続 | SSH の鍵認証で接続する |
| バックアップ | Lightsail の自動スナップショット（1日1回、直近7回分）で、インスタンスごと取る |

### デプロイのしかた

SSH 鍵にパスフレーズがあるので、先に `ssh-agent` に登録してから実行する。コミット済みの内容がデプロイされる。

```bash
eval "$(ssh-agent -s)"
ssh-add -t 1h <デプロイ用の秘密鍵のパス>
bin/kamal deploy
ssh-agent -k
```

- `-t 1h` は、登録した鍵を1時間で使えなくする指定
- `ssh-agent` はターミナルを閉じても残るので、終わったら同じターミナルで `ssh-agent -k` を実行して止める
- 止め忘れは `ps -o pid,lstart,cmd -C ssh-agent` で確かめ、`pkill -u "$USER" -x ssh-agent` でまとめて止める（鍵のファイルは消えない）

初回デプロイ時の実測（2GB のサーバー）：全体の使用は約 920MB（アプリ約 305MiB、PostgreSQL 約 97MiB、kamal-proxy 約 9MiB）で、ADR-0010 の見積もりの範囲。

### 開発環境との違い

| 項目 | 開発（WSL の `hirudoki-dev`） | 本番 |
|---|---|---|
| Rails の動かし方 | `bin/dev`（ポート 3001） | コンテナ |
| PostgreSQL | 18（Ubuntu のパッケージ）。パスワードなしのソケット接続 | 18（コンテナ）。パスワードあり |
| キャッシュ | `memory_store` | Solid Cache |
| ジョブ・WebSocket | プロセス内（async） | Solid Queue・Solid Cable |

開発環境は [app-factory](https://github.com/kurahashi-rx/app-factory) の `lines/bootstrap/setup.sh` と `template.rb` で作った。

## DB の一覧

PostgreSQL の中に、用途ごとに DB（データベース）を分けている。業務データが入るのは「業務」の DB だけで、「システム」は Rails を動かすための DB。
設定は `config/database.yml`、業務の DB のテーブルの中身は [ER 図](er.md)、システム用の DB の列は下の表の定義ファイル、システム用のテーブルを追加した理由は [README](../README.md) にある。

### 本番（PostgreSQL のコンテナの中）

| 分類 | DB | 設定の名前 | 作るもの | 中身 | 定義 |
|---|---|---|---|---|---|
| **業務** | `hirudoki_production` | `primary` | 自分たちのマイグレーション | 課題で決まっている業務データと、弁当の画像の情報（Active Storage） | `db/migrate/`、`db/schema.rb` |
| システム | `hirudoki_production_cache` | `cache` | Solid Cache | キャッシュ。管理者と利用者のログインの試行回数もここで数える | `db/cache_schema.rb` |
| システム | `hirudoki_production_queue` | `queue` | Solid Queue | ジョブの順番待ちと実行の記録 | `db/queue_schema.rb` |
| システム | `hirudoki_production_cable` | `cable` | Solid Cable | 画面のリアルタイム更新のメッセージ | `db/cable_schema.rb` |

どの DB にも、Rails が管理用の `schema_migrations` と `ar_internal_metadata` を自動で作る。

### 開発・テスト（手元の PostgreSQL）

| 分類 | DB | 使うもの | 中身 |
|---|---|---|---|
| **業務** | `hirudoki_development` | 開発サーバー（`bin/dev`）、`bin/rails console` など。手元で画面を触るときのデータはここに入る | 本番の `hirudoki_production` と同じテーブル。シードのデータと、画面から登録したデータ |
| テスト | `hirudoki_test` | 自動テスト（RSpec）と `bin/ci` | テーブルは業務の DB と同じ。データはテスト中だけ入り、ふだんは空 |

`hirudoki_test` は、テストが開発用のデータを書き換えたり消したりしないように分けてある DB。

- `bundle exec rspec`：各テストが必要なデータを作り、終わるたびに取り消す
- `bin/ci`：RSpec のほか、シードが最初から流れるかをこの DB で確かめ、最後に空に戻す
- テーブルは `db/schema.rb` から作られる。いつでも作り直されるので、残したいデータは入れない
- GitHub Actions の CI は、手元のこの DB ではなく、実行のたびに用意する使い捨ての PostgreSQL に同じ名前の DB を作って使う

システム用の DB は手元にはない。キャッシュ・ジョブ・WebSocket は、DB を使わない方式で動く（「開発環境との違い」）。

### PostgreSQL が自分で作る DB

`psql -l` などで一覧を出すと見えるが、アプリは使わない。消さない。

| DB | 役割 |
|---|---|
| `postgres` | 管理用の接続先 |
| `template0`・`template1` | 新しい DB を作るときのひな形 |
| `hirudoki`（本番だけ） | PostgreSQL の Docker イメージが、`POSTGRES_USER` と同じ名前で最初に作る空の DB |

## 全画面に共通する入力の確認

送られた値に NUL 文字があると、`ApplicationController` が何も処理せず 422 を返す（本文は空）。PostgreSQL や bcrypt に渡ると 500 になるため。アップロードのファイル名は、UTF-8 でないものも同じように弾く。画面を足すときは `ApplicationController` を継承すれば効く。

## 全画面に共通する入力エラーの出し方

エラーの文は `shared/_field_errors` で項目の下に出す。入力欄には `ApplicationHelper#field_aria` の結果を `aria:` に渡し、エラーがあるときに `aria-invalid` と、エラーの文を指す `aria-describedby` を付ける。フォームに項目を足すときは両方を書く。

## 利用者の画面のレイアウト

`layouts/application`。ヘッダーにメニュー（☰）・見出し（`content_for :title`）・右上の「ログイン」か「ログアウト」を出す。メニューは `shared/_user_menu` で、作成済みの画面だけを載せる（画面を作ったらリンクを足す）。管理者のログイン画面は、ヘッダーのない `layouts/admin_login`。

## 利用者のログイン

| 項目 | 内容 |
|---|---|
| 入口の確認 | ログインが必要な画面のコントローラーは `before_action :require_user` を書く（`concerns/user_authentication.rb`。`ApplicationController` が取り込む）。開こうとした画面は GET のときだけセッションに控え、ログイン後に移る |
| ログイン | `/login`、ログアウトは `DELETE /logout`。`session[:user_id]` に持つ。試行は同じ接続元から3分に10回まで（管理者とは別に数える。`concerns/login_rate_limit.rb`） |
| セッション | ログインとログアウトで作り直すので、同じブラウザの管理者のログインも切れる |

## 管理画面の入口

| 項目 | 内容 |
|---|---|
| 入口の確認 | `/admin` 配下はログインが必要（ログイン画面を除く）。`Admin::BaseController` の `before_action` で確かめるので、管理画面のコントローラーはこれを継承する |
| ログイン | `/admin/login`。`has_secure_password`（ADR-0003）で確かめ、`session[:admin_id]` に持つ。試行は同じ接続元から3分に10回まで |
| レイアウト | ログイン後の画面は `layouts/admin`（メニュー・見出し・「管理者」タグ・ログアウト） |
| メニュー | 弁当、配達エリア、献立、注文を行き来する。`shared/_admin_menu`（開閉の部品は利用者と共通の `shared/_header_menu`）の `<details>` で開閉し、画面を離れるときに Stimulus の `menu_controller.js` で閉じる（ADR-0022）。新しい管理機能を作ったらリンクを足す |

## シード

`db/seeds.rb` で、管理者1件、利用者1件、弁当5件（うち非販売1件）、配達エリア3件（うち無効1件）、日別献立を作る。メール（管理者・利用者）・弁当名・郵便番号で探して無いときだけ作るので、何度流しても増えず、画面で直した値も上書きしない。

日別献立は、流した日（日本時間）から翌月末まで、毎日4タイプを1件ずつ作る。弁当はそのタイプの販売中のうち表示順が最初のもので、提供数上限は30。その日にそのタイプの献立があれば作らない。注文できるのは当日〜14日先なので、評価が提出の何日もあとになるときは流し直す。

本番では、起動時の `db:prepare` でシードが流れるのは DB を新しく作るときだけ。今の本番 DB は作成済みなので、シードを含むコミットをデプロイしたあとに手で流す（`ssh-agent` への登録は「デプロイのしかた」と同じ）。

```bash
bin/kamal app exec "bin/rails db:seed"
```

## 本番データの初期化

本番のデータを、シードだけの状態に戻す手順。提出の直前（評価担当者が、まっさらな状態から確かめられるように）と、荒らされたときに使う。

元に戻せないので、先に Lightsail の画面でインスタンスの手動スナップショットを取り、完了を待つ。`ssh-agent` への登録は「デプロイのしかた」と同じ。次の3つを順に実行する。

1. 画像を消す

```bash
bin/kamal app exec --reuse "bin/rails runner 'ActiveStorage::Attachment.order(id: :desc).each(&:purge)'"
```

画像の本体は DB ではなくディスク（`hirudoki_storage`）にあり、手順2だけではファイルが残るので、先に消す。id の大きい順にするのは、縮小した画像を元の画像より先に、その場で消すため。

2. 全テーブルの行を消して、シードを入れ直す

```bash
bin/kamal app exec --reuse "env DISABLE_DATABASE_ENVIRONMENT_CHECK=1 bin/rails db:seed:replant"
```

テーブルは残り、行だけが消える。環境変数は、本番での全削除を止める Rails の安全装置を、この1回だけ外すもの。`db:seed` だけでは、画面から入れたデータや変えた値が残る。cache・queue・cable の DB も同じ対象なので、中身が空になる。

3. アプリを起動し直す

```bash
bin/kamal app boot
```

手順2で Solid Queue のプロセスの登録も消えるので、登録し直させる。

シードに画像はないので、終わったら弁当の画像を管理画面から登録する。

## ディレクトリの役割

Rails 標準と違うところだけを書く。

| 場所 | 役割 |
|---|---|
| `app/models/` | Active Record のモデルのほかに、テーブルのない判定・計算のクラス（`DailyMenuCalendar`、`OrderPrice`）も置く（ADR-0025）。消費税率は `OrderPrice` の定数だけに書く |
| `spec/` | テスト（RSpec）。`test/` は使わない |
| `spec/config/` | アプリの設定を確かめるスペック |
| `spec/support/capybara_chrome_reset.rb` | Chrome 158 以降の問題の回避策（ADR-0006）。Capybara を上げたら最初に確認する |
| `.claude/skills/` | Claude Code のスキル。進め方（`docs/development-flow.md`）の要件定義、基本設計と、STEP ごとに1つ置く（`/define-requirements`、`/basic-design`、`/feature-design`、`/feature-build`、`/feature-release`）。`/check-requirements` は、成果物を課題とレギュレーションに突き合わせる |
| `docs/requirements/` | 課題の仕様とレギュレーション。絶対条件で、ADR や仕様書より優先する。書き換えない。課題文は git の管理外で、手元にだけ置く（リポジトリにはフォルダだけがある） |
| `docs/adr/` | 設計判断の記録 |
| `docs/specs/` | 機能ごとの仕様書（ルール、作るもの、テストの種類）と、全体のユースケース一覧（`usecases.md`）、どの機能にも共通の決まり（`common.md`）。新しい仕様書は、ひな形（`_template.md`）から `<機能>.md` を1ファイルで作る。配達エリアと献立だけは、前の進め方で作った `<機能>/` のフォルダ（`spec.md`・`design.md`・`tests.md`）のまま残す |
| `docs/testing.md` | どの機能にも共通のテストの決まり |
| `docs/review.md` | どの機能にも共通のレビューの決まり |
| `docs/reviews/` | レビューの記録。書式は `docs/review.md` の4章 |
| `docs/er.md` | 業務データの DB のテーブルの ER 図。テーブルを追加・変更したら、同じコミットで直す |
| `docs/features.md` | 機能一覧。画面の名前・URL・コントローラー・ユースケースの対応と、作る順番（マイルストーン） |
| `docs/wireframes/` | ワイヤーフレーム。`all-screens.html` は画面遷移図と全画面のざっくりした絵。状態が多い画面の詳細は、まとまりごとに1ファイル（`order.html` など）。`bento/` は M1 で描いた弁当まわり。配達エリアと献立の詳細は `docs/specs/<機能>/wireframe.html` |
| `docs/development-flow.md` | 開発の進め方（フェーズ、STEP、AI の使い分け） |
| `docs/worklog.md` | 作業ログ。提出物の1つ |
| `config/ci.rb` | `bin/ci` の手順。RSpec と Tailwind のビルドに差し替えてある |
| `.github/workflows/ci.yml` | CI。本番用イメージが作れるかを確かめる `docker-build` ジョブを足してある |
| `mise.toml` | 手元の Ruby の版。`.ruby-version` と同時に変える |

## 未決事項

- ヘルスチェック（`/up`）は、アプリの起動だけを見ていて、DB の接続を確かめない。足すなら、デプロイの切り替えに使う `/up` は変えず、別の URL にする案（2027-01-02 時点では直さない。監視がないので、足すだけでは気づけない）
- `config/routes.rb` の並び順と書き方：`root` を一番上にし、`menus` と `mypage` は `resources`・`resource` で書ける（次に `routes.rb` を触るときに直す）
- 献立の更新に、改ざんで配列だけの値が届くと 422 ではなく 400 になる。400 のままでよいが、`Admin::DailyMenusController#update_params` のコメントが動きと違う（次に触るときに直す）
