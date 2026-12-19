# hirudoki の構成

最終更新：2026-12-20（M0「本番の疎通」の初回デプロイ前）

「ひるどき」は、お昼のお弁当を注文できる Rails 8.1 アプリ。今は仮のトップページ1枚だけで、テーブルはまだ無い。
この資料は「今どうなっているか」の全体図。課題の仕様（絶対条件）は `docs/requirements/`、設計判断の理由は `docs/adr/`、マイルストーンごとの仕様は `docs/specs/` に書く。
構成を変えたら、この資料も同じコミットで直す。

## 本番の構成

**まだデプロイしていない。** 以下は ADR-0008〜0012 で決めた形で、設定は `config/deploy.yml` にある。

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
| サーバー | 東京リージョンの 2GB プラン。最新の Ubuntu LTS、スワップ 2GB（ADR-0010） |
| URL と HTTPS | `hirudoki.<取得済みのドメイン>`。Cloudflare は DNS のみで、kamal-proxy が Let's Encrypt の証明書で終端する（ADR-0011） |
| イメージ | Rails が生成した `Dockerfile` から作る |
| DB のマイグレーション | コンテナの起動時に `bin/docker-entrypoint` が `db:prepare` を実行する |
| キャッシュ・ジョブ・WebSocket | Solid Cache・Solid Queue・Solid Cable（Rails 8 の標準）。それぞれ別の DB を使う |
| 画像 | Active Storage のディスク保存（`/rails/storage`） |
| 秘密情報 | `.kamal/secrets` で取り出し方を決め、環境変数で渡す。今は `RAILS_MASTER_KEY` だけ。DB のパスワードは Rails credentials から取り出す（ADR-0012） |
| デプロイの接続 | `ubuntu` ユーザーに SSH 鍵 `~/.ssh/hirudoki_lightsail` で接続する |
| バックアップ | Lightsail の自動スナップショット（1日1回、直近7回分）で、インスタンスごと取る |

### 開発環境との違い

| 項目 | 開発（WSL の `hirudoki-dev`） | 本番 |
|---|---|---|
| Rails の動かし方 | `bin/dev`（ポート 3001） | コンテナ |
| PostgreSQL | 18（Ubuntu のパッケージ）。パスワードなしのソケット接続 | 18（コンテナ）。パスワードあり |
| キャッシュ | `memory_store` | Solid Cache |
| ジョブ・WebSocket | プロセス内（async） | Solid Queue・Solid Cable |

開発環境は [app-factory](https://github.com/kurahashi-rx/app-factory) の `lines/bootstrap/setup.sh` と `template.rb` で作った。

## ディレクトリの役割

Rails 標準と違うところだけを書く。

| 場所 | 役割 |
|---|---|
| `spec/` | テスト（RSpec）。`test/` は使わない |
| `spec/config/` | アプリの設定を確かめるスペック |
| `spec/support/capybara_chrome_reset.rb` | Chrome 158 以降の問題の回避策（ADR-0006）。Capybara を上げたら最初に確認する |
| `docs/requirements/` | 課題の仕様とレギュレーション。絶対条件で、ADR や仕様書より優先する。書き換えない。課題文は git の管理外で、手元にだけ置く（リポジトリにはフォルダだけがある） |
| `docs/adr/` | 設計判断の記録 |
| `docs/specs/` | マイルストーンごとの仕様・設計・テスト観点と、全体のユースケース一覧（`usecases.md`） |
| `docs/worklog.md` | 作業ログ。提出物の1つ |
| `config/ci.rb` | `bin/ci` の手順。RSpec と Tailwind のビルドに差し替えてある |
| `.github/workflows/ci.yml` | CI。本番用イメージが作れるかを確かめる `docker-build` ジョブを足してある |
| `mise.toml` | 手元の Ruby の版。`.ruby-version` と同時に変える |

決めたが、まだ入っていないもの：

- 認証の bcrypt（ADR-0003）。`Gemfile` ではコメントアウトのまま
- Active Storage のテーブル（ADR-0009）

## 未決事項

- 提出時のリポジトリの見せ方（公開するか、評価担当者を招待するか）。今は private
- シードの献立の日付の決め方。注文できるのは当日〜14日先なので、評価が提出の何日もあとでも試せるようにする
