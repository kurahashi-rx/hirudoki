# ひるどき

お昼のお弁当を注文できる、日替わり弁当宅配サイト。

- 今の構成：[docs/architecture.md](docs/architecture.md)
- 設計判断の理由：[docs/adr/](docs/adr/README.md)
- 機能ごとの仕様：[docs/specs/](docs/specs/usecases.md)
- ER 図：[docs/er.md](docs/er.md)
- 機能一覧：[docs/features.md](docs/features.md)
- 開発の進め方：[docs/development-flow.md](docs/development-flow.md)
- 作業ログ：[docs/worklog.md](docs/worklog.md)

## 稼働環境とテストアカウント

- 稼働環境の URL：https://hirudoki.kurahashi-app.com

| 種類 | ログイン画面 | メールアドレス | パスワード |
|---|---|---|---|
| 管理者 | [/admin/login](https://hirudoki.kurahashi-app.com/admin/login) | `admin@example.com` | `pSUx1@mGpxI44F` |
| 利用者 | [/login](https://hirudoki.kurahashi-app.com/login) | `user@example.com` | `kT7#qWm2vRz9Ld` |

手元でも、シードで作るので同じアカウントが使えます。

## 未実装の機能

課題の機能のうち、今は次のことができません。

- 利用者：弁当の詳細ページ（平均評価と評価の一覧を含む）を見る
- 利用者：注文のキャンセル、個数の変更、評価の投稿
- 利用者：定期注文の設定（一覧・登録・編集・無効化）
- 利用者：アカウント情報の編集（課題では任意）
- 管理者：定期注文からの注文の生成
- 管理者：注文の詳細を見る、ステータスの変更、注文一覧の氏名・提供日での絞り込み
- 管理者：製造・配達リスト
- 管理者：利用者の一覧・詳細と、月別の請求金額

課題で求められているシードのうち、定期注文設定は、定期注文の機能が未実装のため入れていません。

## セットアップ手順

Ubuntu（WSL を含む）で動かす前提です。上から順に実行してください。

### 1. 必要なものを入れる

| 必要なもの | 用途 |
|---|---|
| Ruby（[.ruby-version](.ruby-version) の版） | アプリを動かす。[mise](https://mise.jdx.dev/) を使う場合は、手順3の中で入れる |
| PostgreSQL 18 | データベース（Ubuntu 26.04 は標準のパッケージが18） |
| `build-essential`、`libpq-dev`、`libyaml-dev` | gem のビルド |
| libvips | 弁当の画像の確認と縮小 |
| Google Chrome | システムスペック（ブラウザを使うテスト）を動かす場合だけ（入れ方は手順5） |

パッケージの一覧を更新する（新しい環境では、これがないと次のインストールが失敗します）：

```bash
sudo apt update
```

PostgreSQL とビルド用のパッケージを入れる：

```bash
sudo apt install postgresql build-essential libpq-dev libyaml-dev libvips
```

### 2. データベースのロールを用意する

`config/database.yml` にはユーザー名もパスワードも書いていないので、今の OS ユーザーと同じ名前のロールに、ソケットで接続します。そのロールを、DB を作れる権限つきで作ります（すでにあれば不要）。

```bash
sudo -u postgres createuser --createdb "$(whoami)"
```

### 3. 取得してセットアップする

リポジトリを取得して、フォルダに入る：

```bash
git clone https://github.com/kurahashi-rx/hirudoki.git
```

```bash
cd hirudoki
```

Ruby を mise で入れる場合は、次の4つを順に実行する（すでに mise があれば、最後の `mise install` だけ）。くわしくは [mise の公式の手順](https://mise.jdx.dev/getting-started.html)。

mise を入れる：

```bash
curl https://mise.run | sh
```

bash で mise が有効になるように設定する：

```bash
echo 'eval "$(~/.local/bin/mise activate bash)"' >> ~/.bashrc
```

設定を今のターミナルに読み込む：

```bash
source ~/.bashrc
```

Ruby を入れる：

```bash
mise install
```

gem を入れ、DB とシードを作り、そのまま開発サーバーを起動する：

```bash
bin/setup
```

### 4. 画面を開く

- 利用者：http://localhost:3001/login を開き、上の表の利用者でログインします
- 管理者：http://localhost:3001/admin/login を開き、上の表の管理者でログインします

### 5. 次からの起動とテスト

開発サーバーを起動する（止めるときは Ctrl+C）：

```bash
bin/dev
```

テストには、ブラウザを使うもの（システムスペック）があるので、Google Chrome を入れる（すでにあれば不要。入っていないと、そのテストが失敗します）：

```bash
curl -fsSL -o /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
```

```bash
sudo apt install -y /tmp/chrome.deb
```

テストの前に、画面の CSS をビルドする：

```bash
bin/rails tailwindcss:build
```

テストを実行する：

```bash
bundle exec rspec
```

### 補足

- `config/master.key` は、手元で動かすだけなら要りません（使うのは本番へのデプロイです）
- `.s.PGSQL.5432` に接続できないと出たら、`pg_lsclusters` でポート番号を確かめ、`echo 'export PGPORT=その番号' >> ~/.bashrc && source ~/.bashrc` を実行してから、もう一度試してください
- 日別献立のシードは、流した日から翌月末までの分です。日がたって足りなくなったら、次のコマンドを実行してください（増えるのは足りない日だけです）

```bash
bin/rails db:seed
```

本番へのデプロイの手順は [docs/architecture.md](docs/architecture.md#デプロイのしかた) にあります。本番のデータをシードだけの状態に戻す手順は [docs/architecture.md](docs/architecture.md#本番データの初期化) にあります。

## 追加したテーブル

課題の「データベース設計」にないテーブルと、追加した理由。

### Active Storage（業務データと同じ DB に3テーブル）

弁当の画像機能（M3）で使う。課題の「すべてのテーブルに作成日時・更新日時」に合わせ、標準のマイグレーションに日時の列を足している。

| テーブル | 役割 |
|---|---|
| `active_storage_blobs` | 画像ファイルの情報（ファイル名・種類・サイズなど） |
| `active_storage_attachments` | どの弁当の画像かの対応づけ |
| `active_storage_variant_records` | 縮小した画像の記録 |

- **理由**：画像の保存・縮小・配信・削除を、自作せずに Rails 標準の仕組みに任せるため
- **検討した代替案**：弁当テーブルに画像のファイル名の列を足す案。テーブルは増えないが、アップロードや配信の処理を自作することになるので採用しない（[ADR-0009](docs/adr/0009-store-images-on-disk.md)）

### Solid Queue・Solid Cache・Solid Cable（本番だけ。業務データとは別の DB に15テーブル）

| gem | 役割 | DB | テーブル |
|---|---|---|---|
| Solid Queue | ジョブ（裏で動かす処理）の順番待ち | `hirudoki_production_queue` | `solid_queue_` で始まる13テーブル |
| Solid Cache | キャッシュ | `hirudoki_production_cache` | `solid_cache_entries` |
| Solid Cable | 画面のリアルタイム更新 | `hirudoki_production_cable` | `solid_cable_messages` |

- **理由**：Rails 8 の標準の構成を崩さずに使い、独自の設定による不具合を避けるため。業務データの DB には混ざらない。列は gem の標準のまま使う（変えると、gem の更新で動かなくなるおそれがある）
- **検討した代替案**：Solid 系を外し、プロセスのメモリで済ませる案。テーブルは増えないが、標準から外す設定が増え、再起動でキャッシュと未実行のジョブが消えるので採用しない（[ADR-0008](docs/adr/0008-deploy-to-lightsail-with-kamal.md)）
