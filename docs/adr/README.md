# ADR（設計判断の記録）

後から「なぜこうなっているのか」を知りたくなる判断を、1判断1ファイルで残す。

- ファイル名：`NNNN-短い英語名.md`（例：`0002-use-sku-for-inventory.md`）
- 見出し：ステータス／コンテキスト／決定／結果
- 決定を覆すときは古いファイルを書き換えず、新しい ADR を足して古い方を「置き換え済み（→ NNNN）」にする
- 何度も参照されそうな判断だけ ADR にする。小さな判断は、機能の中だけのものなら仕様書の「受験者の判断」「設計の判断」の表に、それ以外はコミットメッセージに残す

| 番号 | タイトル | ステータス |
|---|---|---|
| [0001](0001-use-postgresql.md) | DB に PostgreSQL を採用する | 承認済み |
| [0002](0002-deploy-to-heroku.md) | 稼働環境に Heroku を使う | 置き換え済み（→ 0008） |
| [0003](0003-authentication-with-has-secure-password.md) | 認証は has_secure_password で自作する | 承認済み |
| [0004](0004-store-images-in-database.md) | 弁当の画像は Active Storage で PostgreSQL に保存する | 置き換え済み（→ 0009） |
| [0005](0005-mobile-first-single-layout.md) | UI はスマホ幅の1レイアウトで作り、UI ライブラリは使わない | 承認済み |
| [0006](0006-workaround-capybara-chrome-reset.md) | Capybara のセッションリセットが Chrome 158 以降で失敗する問題を、テスト側で回避する | 承認済み |
| [0007](0007-no-solid-adapters-on-heroku.md) | 本番のキャッシュ・ジョブ・WebSocket は Solid 系を使わず、プロセス内で済ませる | 置き換え済み（→ 0008） |
| [0008](0008-deploy-to-lightsail-with-kamal.md) | Kamal で Amazon Lightsail にデプロイする | 承認済み |
| [0009](0009-store-images-on-disk.md) | 弁当の画像は Active Storage でサーバーのディスクに保存する | 承認済み |
| [0010](0010-lightsail-2gb-instance.md) | インスタンスは東京リージョンの 2GB プランにする | 承認済み |
| [0011](0011-https-with-kamal-proxy.md) | サブドメインで公開し、HTTPS は kamal-proxy の Let's Encrypt で終端する | 承認済み |
| [0012](0012-db-password-in-rails-credentials.md) | 本番の DB パスワードは Rails credentials に保存する | 承認済み |
| [0013](0013-deploy-manually-from-local.md) | デプロイは手元の PC から手動で実行する | 承認済み |
| [0014](0014-time-zone-asia-tokyo.md) | 日時は timestamptz で保存し、タイムゾーンは日本時間にする | 承認済み |
