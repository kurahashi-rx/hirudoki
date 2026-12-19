# 0002. 稼働環境に Heroku を使う

## ステータス

置き換え済み（→ 0008）。2026-12-14 に承認し、2026-12-19 に置き換えた

## コンテキスト

提出物として、評価担当者が動作確認できる URL が必要。提出から確認・面談まで日数が空く可能性がある。
開発時間は30時間で、インフラ構築に時間をかけたくない。
以前、AWS Lightsail＋Cloudflare Tunnel で Rails を公開した際、Turbo・Stimulus が正しく動かなかった（原因は未特定）。

## 検討した案

| 案 | 良い点 | 採用しない理由 |
|---|---|---|
| Heroku（Eco＋Postgres Essential-0） | `git push` でデプロイでき、Rails の情報が多い。DB に期限がない | ―（採用） |
| Render 無料プラン | 費用0円 | 無料 DB は30日で期限が切れる。スリープ後の初回表示に約1分かかる |
| Lightsail＋Kamal | Rails 8 標準のデプロイ方法 | サーバー設定に時間がかかる。前回の不具合の原因調査も要る |

## 決定

Heroku を使う。Web は Eco dyno、DB は Heroku Postgres Essential-0。

## 結果

- 月 $10 程度の費用がかかる（提出・評価が終わったら止める）
- Eco dyno は一定時間アクセスがないとスリープし、初回表示に数秒かかる
- ディスクは再起動で消えるため、画像はディスクに置けない（0004）
- Rails 8 標準の Solid Cache・Solid Queue・Solid Cable は DB を別に要求するため、本番の設定を Heroku 向けに見直す（別 ADR）
