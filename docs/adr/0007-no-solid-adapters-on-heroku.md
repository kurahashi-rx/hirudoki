# 0007. 本番のキャッシュ・ジョブ・WebSocket は Solid 系を使わず、プロセス内で済ませる

## ステータス

置き換え済み（→ 0008）。2026-12-16 に承認し、2026-12-19 に置き換えた

## コンテキスト

Rails 8 の標準では、本番のキャッシュ（Solid Cache）・ジョブ（Solid Queue）・WebSocket（Solid Cable）が、それぞれ別の PostgreSQL の DB を使う。
稼働環境の Heroku（0002）では、Heroku Postgres Essential-0 の DB が1つだけで、接続先も環境変数 `DATABASE_URL` の1つしか渡されない。
本課題では、メール送信などの非同期処理も、リアルタイム配信も要件にない。Web プロセス（dyno）も1つで動かす。

## 検討した案

| 案 | 良い点 | 採用しない理由 |
|---|---|---|
| memory_store・async にして、Solid 系の gem を外す | 設定が一番少ない。DB が1つで済み、使わない gem やテーブルが残らない | ―（採用） |
| Solid 系のテーブルを1つの DB に同居させる | Rails 8 の標準に近い。再起動してもジョブやキャッシュが残る | 設定とテーブルが増えるが、今の要件では使い道がない |
| Heroku Postgres を4つ用意する | 標準の設定のまま使える | 費用が4倍になる |
| Redis（Heroku Key-Value Store）を足す | 定番の構成 | 追加の費用と設定がかかる |

## 決定

- 本番の `config.cache_store` は `:memory_store`、`config.active_job.queue_adapter` は `:async`、`config/cable.yml` の本番は `async` にする
- `config/database.yml` の本番は `DATABASE_URL` の1つだけにする
- `solid_cache`・`solid_queue`・`solid_cable` の gem と、その設定ファイル・スキーマ・`bin/jobs` を消す

## 結果

- キャッシュと未実行のジョブは、dyno の再起動（1日1回以上）で消える。本課題では困らない
- dyno を2つ以上に増やすと、キャッシュと WebSocket の配信が dyno ごとに分かれる。増やすときはこの ADR を見直す
- 非同期処理が必要になったら、Solid Queue を1つの DB に同居させる案から検討する
