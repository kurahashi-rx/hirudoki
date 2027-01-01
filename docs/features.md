# 機能一覧

どの機能（今は画面だけ）がどれだけあり、どのコードが動くかを見渡すための一覧。画面の配置と行き来は[全画面のワイヤーフレーム](wireframes/all-screens.html)、何ができるかは[ユースケース一覧](specs/usecases.md)、作る順番は下の「作る順番」を参照。

- 正は `bin/rails routes`（アプリの入口を全部出すコマンド）。この一覧は、そこに出ない画面の名前とユースケースの番号を補う
- 「処理」は `コントローラー#アクション`。ファイルの場所はここから決まる。`admin/bentos#index` なら、処理は `app/controllers/admin/bentos_controller.rb` の `index`、画面は `app/views/admin/bentos/index.html.erb`
- 状態が「予定」の行は、課題から見積もった画面。URL と処理は機能の設計（STEP1）で決めて埋める。画面を分ける・まとめるときは行を直す
- 登録や削除のように、画面を持たない操作は行にせず、「できること」に書く
- バッチのように画面と関係なく動くものを作ったら、見出しを分けて足す

## 利用者

| 画面 | URL | 処理 | できること | ユースケース | 状態 |
|---|---|---|---|---|---|
| トップ | `/` | `pages#home` | 画面は持たず、ログイン中はマイページ、未ログインは献立一覧へ移る | − | あり |
| 利用者登録 | `/signup` | `users#new` | 登録（してそのままログイン） | U1 | あり |
| ログイン | `/login` | `sessions#new` | ログイン | U2 | あり |
| 献立一覧 | `/menus` | `menus#index` | 提供日・弁当タイプで絞り込む | U3 | あり |
| 弁当の詳細 | | | 平均評価と評価の一覧を見る | U4 | 予定 |
| 注文 | `/orders/new` | `orders#new` | 注文（送信は `orders#create`） | U5 | あり |
| マイページ | `/mypage` | `mypage#show` | 注文履歴を見る、注文へ進む（予定：定期注文へ進む） | U6 | あり |
| 注文の詳細 | `/orders/:id` | `orders#show` | 見る（予定：キャンセル、個数の変更、評価の投稿） | U6〜U9 | あり |
| 定期注文の一覧 | | | 見る | U10 | 予定 |
| 定期注文の登録 | | | 登録 | U10 | 予定 |
| 定期注文の編集 | | | 編集、無効化 | U10 | 予定 |
| アカウント情報の編集 | | | 編集 | U11（任意） | 予定 |

利用者のログアウトは画面を持たず、利用者の画面のヘッダーからする（`DELETE /logout`、`sessions#destroy`）。

## 管理者

| 画面 | URL | 処理 | できること | ユースケース | 状態 |
|---|---|---|---|---|---|
| 管理者ログイン | `/admin/login` | `admin/sessions#new` | ログイン | A1 | あり |
| 弁当一覧 | `/admin/bentos` | `admin/bentos#index` | 見る、弁当タイプで絞り込む | A2 | あり |
| 弁当の登録 | `/admin/bentos/new` | `admin/bentos#new` | 登録、画像の登録 | A2 | あり |
| 弁当の詳細 | `/admin/bentos/:id` | `admin/bentos#show` | 見る、販売切替（`admin/bentos/sales#update`）、削除（`admin/bentos#destroy`） | A2 | あり |
| 弁当の編集 | `/admin/bentos/:id/edit` | `admin/bentos#edit` | 編集、画像の差し替え（送信は `admin/bentos#update`） | A2 | あり |
| 配達エリア一覧 | `/admin/delivery_areas` | `admin/delivery_areas#index` | 見る、有効切替（`admin/delivery_areas/activations#update`）、削除（`admin/delivery_areas#destroy`） | A3 | あり |
| 配達エリアの登録 | `/admin/delivery_areas/new` | `admin/delivery_areas#new` | 登録 | A3 | あり |
| 配達エリアの編集 | `/admin/delivery_areas/:id/edit` | `admin/delivery_areas#edit` | 編集（送信は `admin/delivery_areas#update`） | A3 | あり |
| 日別献立一覧 | `/admin/daily_menus` | `admin/daily_menus#index` | 見る | A4 | あり |
| 日別献立の登録 | `/admin/daily_menus/new` | `admin/daily_menus#new` | 登録 | A4 | あり |
| 日別献立の編集 | `/admin/daily_menus/:id/edit` | `admin/daily_menus#edit` | 編集（送信は `admin/daily_menus#update`）、削除（`admin/daily_menus#destroy`） | A4 | 予定 |
| 定期注文の生成 | | | 対象日を指定して生成、結果を見る | A5 | 予定 |
| 注文一覧 | `/admin/orders` | `admin/orders#index` | 見る（予定：氏名・提供日で絞り込む） | A6 | あり |
| 注文の詳細 | | | 見る、ステータスの変更 | A6 | 予定 |
| 製造・配達リスト | | | 日付を指定して見る | A7 | 予定 |
| 利用者一覧 | | | 見る | A8 | 予定 |
| 利用者の詳細 | | | 見る、月別の請求額を見る | A8、A9 | 予定 |

管理者のログアウトは画面を持たず、どの管理画面のヘッダーからもできる（`DELETE /admin/logout`、`admin/sessions#destroy`）。

## 作る順番

| # | マイルストーン | 実現ユースケース | 終わったときの状態 |
| --- | --- | --- | --- |
| M0 | 本番の疎通 | app-factory でリポジトリ作成、VPS の用意と安全設定、Kamal の設定（`config/deploy.yml`、Postgres の accessory）、仮のトップページ | 本番 URL（HTTPS）で画面が出る |
| M1 | 最初のミニリリース | 管理者ログイン（A1）、弁当の登録・一覧（A2 の一部） | 本番で管理者がログインして弁当を登録できる |
| M2 | 中心のシナリオ通す | 配達エリア（郵便番号の一意制約を含む）・献立（A3・A4 の一部）、利用者登録・ログイン（U1・U2）、献立一覧（U3）、注文（U5。締切・残数・個数・提供日・料金計算・初期値の業務ルールまで）、注文履歴（U6）、管理者の注文一覧（A6 の一部） | 本番で「登録 → 注文 → 確認」が一通り動く |
| M3 | マスタ管理の仕上げ | A2〜A4（削除制約、一意制約（配達エリアの郵便番号と、献立の同じ提供日・同じ弁当タイプは M2 で済み）、販売・有効切替、画像） | 管理者のマスタ操作がルールどおり |
| M4 | 注文の仕上げ | 弁当の詳細（U4）。U3・U5 の業務ルールは M2 で済み | 弁当の詳細から注文まで進める |
| M5 | マイページ | U6〜U9（キャンセル、個数変更、評価） | 締切前の変更・評価がルールどおり |
| M6 | 定期注文 | U10、A5 | 設定と生成がルールどおり（スキップ・重複防止） |
| M7 | 管理者の残り | A6〜A9（ステータス変更、製造・配達リスト、請求） | 管理者の機能がそろう |
| M8 | 仕上げ・提出 | リファクタリング、シード、README、スマホ確認、U11（任意。時間が余れば） | 提出できる |

- 計画の時間と実績は、[作業ログ](worklog.md)の「マイルストーンごとの計画と実績」を参照
- 難所は、業務ルールが込み入る定期注文の生成、残数、料金計算。設計を厚めに書く
