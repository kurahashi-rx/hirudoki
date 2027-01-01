# ADR（設計判断の記録）

後から「なぜこうなっているのか」を知りたくなる判断を、1判断1ファイルで残す。

- ファイル名：`NNNN-短い英語名.md`（例：`0002-use-sku-for-inventory.md`）
- 見出し：ステータス／コンテキスト／決定／結果
- 決定を覆すときは古いファイルを書き換えず、新しい ADR を足して古い方を「置き換え済み（→ NNNN）」にする
- 何度も参照されそうな判断だけ ADR にする。小さな判断は、課題の読み方か使い勝手が変わるものなら仕様書の「判断」の表に残す。それ以外は、表に理由を書き残さない（機能の外の判断はコミットメッセージに書く）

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
| [0015](0015-validate-in-model-and-guard-invariants-in-db.md) | 入力はモデルの検証で弾き、変わらない条件だけ DB の制約でも守る | 承認済み |
| [0016](0016-bento-type-as-enum-with-english-keys.md) | 弁当タイプは英語のキーを string で保存し、enum と CHECK 制約で守る | 承認済み |
| [0017](0017-normalize-email-to-lowercase.md) | メールアドレスは小文字にそろえて保存し、形式と一意を検証する | 承認済み |
| [0018](0018-login-rate-limit.md) | ログインの回数制限は rate_limit で行い、超えたら 429 で再表示する | 承認済み |
| [0019](0019-admin-base-controller-and-separate-login.md) | 管理画面は Admin::BaseController で守り、ログイン画面は利用者と分ける | 承認済み |
| [0020](0020-disable-chrome-leak-detection-in-system-specs.md) | システムスペックでは Chrome の流出パスワード確認を切る | 承認済み |
| [0021](0021-normalize-postal-code.md) | 郵便番号は書き方の違いを受け付け、7桁の数字にそろえて保存する | 承認済み |
| [0022](0022-admin-header-menu.md) | 管理画面の行き来は、ヘッダーのメニューにまとめる | 承認済み |
| [0023](0023-reject-null-bytes.md) | NUL 文字を含む送信は、共通の入口で 422 にする | 承認済み |
| [0024](0024-timestamps-on-framework-tables.md) | 作成・更新日時は、業務の DB のテーブルにはすべて付け、システム用の DB のテーブルは標準のまま使う | 承認済み |
| [0025](0025-table-less-classes-in-app-models.md) | テーブルのないクラスも app/models に置き、ApplicationRecord は継承しない | 承認済み |
| [0026](0026-keep-scroll-position-with-turbo-morph.md) | 同じ画面で表示を切り替えるときは、Turbo のページ更新で位置を保つ | 承認済み |
| [0027](0027-one-menu-per-bento-type-in-model.md) | 同じ提供日・同じ弁当タイプの献立は1件だけ、をモデルの検証で守る | 承認済み |
| [0028](0028-weekends-are-serving-days.md) | 土曜・日曜も提供日とし、平日だけにするのは定期注文に限る | 承認済み |
| [0029](0029-check-registration-conditions-on-create-only.md) | 登録できるかどうかの条件は、登録のときだけ検証する | 置き換え済み（→ 0035） |
| [0030](0030-require-user-and-server-side-return-to.md) | 利用者の画面は require_user で守り、開こうとした画面はサーバーが控える | 承認済み |
| [0031](0031-lock-rows-when-placing-orders.md) | 手動の注文は、利用者と献立の行をロックしてから残数と合計を確かめる | 承認済み |
| [0032](0032-scope-user-records-through-current-user.md) | 利用者のデータは current_user から探し、他人のものは 404 にする | 承認済み |
| [0033](0033-lock-bento-type-used-in-daily-menus.md) | 献立で使われている弁当は、弁当タイプを変えられなくする | 承認済み |
| [0034](0034-allow-editing-delivery-areas-in-use.md) | 使われている配達エリアも、名前と郵便番号を変えられるようにする | 承認済み |
| [0035](0035-check-registration-conditions-when-chosen.md) | 登録できるかどうかの条件は、その値を選んだときに検証する | 承認済み |
| [0036](0036-lock-bento-of-ordered-daily-menus.md) | 注文がある献立は、弁当を変えられなくする | 承認済み |
