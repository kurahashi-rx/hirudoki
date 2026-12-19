# M0 本番の疎通

## 仕様

- 目的：Lightsail の本番 URL で、仮のトップページが表示される（計画.md の M0）
- 範囲：Kamal でデプロイするための設定と、仮のトップページ1枚。業務の機能は作らない
- 受け入れ条件
  - `/` が 200 を返し、サイト名「ひるどき」が表示される
  - `/up` が 200 を返す（アプリが起動している）
  - 本番で DB につながる（コンテナ起動時の `db:prepare` が成功し、4つの DB ができる）
  - 本番の `Time.current` が日本時間になっている（締切の判定が手元と本番でずれない）
  - Tailwind の CSS が効いている（スマホ幅で崩れない）
  - ブラウザのコンソールに JavaScript のエラーが出ず、Turbo・Stimulus が読み込まれている（0008 のリスクの確認）
  - もう一度デプロイしても、DB のデータと `/rails/storage` のファイルが残る
- 関係する ADR：0001（PostgreSQL）、0005（スマホ幅の1レイアウト）、0008（Kamal＋Lightsail）、0009（画像はディスク）

## 設計

| 対象 | 変更 | 理由 |
|---|---|---|
| `config/deploy.yml` | `servers` を Lightsail の固定 IP に、`ssh.user` をインスタンスのログインユーザーにする | デプロイ先の指定 |
| `config/deploy.yml` の `accessories.db` | `postgres:18` のコンテナを足す。`POSTGRES_USER` は `hirudoki`。ポートは公開しない。データ用のボリュームは `/var/lib/postgresql` に付ける | 0008。18 以降の公式イメージは、データの置き場所が 17 以前（`/var/lib/postgresql/data`）と違う |
| `config/deploy.yml` の `env` | `DB_HOST: hirudoki-db` と、秘密情報の `HIRUDOKI_DATABASE_PASSWORD` を足す | アプリから DB のコンテナに接続する |
| `.kamal/secrets` | DB のパスワードの取り出し方を足す（値そのものは書かない） | このファイルは git で管理される |
| `config/database.yml` | `production` の `primary` に `host: <%= ENV["DB_HOST"] %>` を足す。cache・queue・cable は `primary` の設定を引き継ぐ | 生成されたままでは、同じコンテナの中の DB につなごうとする |
| `config/environments/production.rb` と `config/deploy.yml` の `proxy` | HTTPS にするなら `assume_ssl`・`force_ssl` と、`proxy` のドメインを設定する | ドメインを決めてから |
| `config/application.rb` | `config.time_zone = "Asia/Tokyo"` にする | 締切は提供日当日の 10:00（課題 3-1）。Rails の既定は UTC で、手元の WSL は日本時間、本番のコンテナは UTC なので、指定しないと手元と本番でずれる |
| `PagesController#home`（新規） | 空のアクション。`config/routes.rb` に `root "pages#home"` | 仮のトップページ |
| `app/views/pages/home.html.erb`（新規） | 見出し「ひるどき」と一言の説明 | 表示の確認用 |
| `app/views/layouts/application.html.erb` | `<main>` を `mx-auto max-w-md px-4 py-8` にする | 0005 |
| `Dockerfile`・Solid 系の設定 | 触らない | 標準のまま使う（0008） |

- 本番の秘密鍵は `RAILS_MASTER_KEY` で渡す（Kamal の標準。`.kamal/secrets` が手元の `config/master.key` から読む）

## テスト観点

| 種類 | ファイル | ケース |
|---|---|---|
| リクエストスペック | `spec/requests/pages_spec.rb` | `GET /` が 200 を返す／本文に「ひるどき」を含む |
| システムスペック | `spec/system/home_spec.rb` | トップページを開くと、見出し「ひるどき」が表示される |

- タイムゾーンは、`Time.zone.name` が `Asia/Tokyo` であることをスペックで確かめる（`spec/config/time_zone_spec.rb`）
- 今の `spec/system/smoke_spec.rb`（`/up` を開くだけ）は `home_spec.rb` に置き換えて消す
- 本番の受け入れ条件は、デプロイ後にブラウザで確かめる
