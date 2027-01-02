# hirudoki

## 作業を始める前に

- `docs/requirements/` の課題の仕様とレギュレーションを読む。**絶対条件**で、ADR や仕様書と食い違うときはこちらを優先し、食い違いを報告する。このファイルは書き換えない。git の管理外なので、手元にないときは作業を始めずに知らせる
- `docs/architecture.md` で今の構成（本番の設定・ディレクトリの役割・未決事項）をつかむ。構成を変えたら、この資料も同じコミットで直す
- `docs/adr/` の ADR を読み、決まっている設計判断に従う。ADR と違うことをしたくなったら、実装せずに理由を添えて提案する

## 技術スタック

- Ruby 4 系（`mise.toml` と `.ruby-version` で固定）／ Rails 8 系
- DB：PostgreSQL（ADR-0001）
- CSS：Tailwind CSS（tailwindcss-rails）
- テスト：RSpec ＋ FactoryBot ＋ Capybara（Minitest は使わない）
- 規約：RuboCop（rubocop-rails-omakase ＋ rubocop-rspec ＋ rubocop-factory_bot）
- CI：GitHub Actions（main への push ごと）。手元の事前チェックは `bin/ci`

## コマンド

| 目的 | コマンド |
|---|---|
| 開発サーバー（ポート 3001） | `bin/dev` |
| テスト全部 | `bundle exec rspec` |
| 規約チェック | `bin/rubocop`（自動修正は `bin/rubocop -a`） |
| push 前の検査（CI と同じ内容。Docker のビルドを除く） | `bin/ci` |

## テストの書き方

テストは `docs/testing.md` に従う。

| テスト種別 | フォルダ |
|---|---|
| モデルスペック | `spec/models/` |
| リクエストスペック | `spec/requests/` |
| システムスペック（ブラウザ） | `spec/system/` |

- システムスペックは headless Chrome で動く（`spec/support/capybara.rb`）
- 画面を含むスペックの前に、Tailwind の CSS がビルドされている必要がある（`bin/dev` 起動中なら自動、なければ `bin/rails tailwindcss:build`）

## ルール

- 仕様書の設計で決めていない判断が必要になったら、勝手に決めずに止めて聞く
- レビューは `docs/review.md` に従う
- `docs/reviews/`（レビューの記録）は、頼まれたとき以外は読まない
- 日時は `Time.current`・`Date.current` を使う（`Time.now`・`Date.today` は、サーバーの時刻設定しだいで締切の判定がずれる）
- テーブルを追加したら、理由を `README.md` に書く（課題の条件）
- Ruby を上げるときは `mise.toml` と `.ruby-version` を同時に書き換えて1コミットにする
- 自分一人だけで開発を進めるため、ブランチや PR は作らず main に直接コミットして push する
- コミットは、どのコミットの時点でもアプリが起動しテストが通る単位に分ける（gem を外す変更と、その設定を消す変更は同じコミットにする）
- push する前に `bin/ci` を通す。push 後の CI が赤なら、次の作業より先に直す
