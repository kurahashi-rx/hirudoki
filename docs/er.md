# ひるどきの ER 図

業務データの11テーブル。正は `db/schema.rb` で、テーブルを追加・変更したら、この図も同じコミットで直す。
「画面は M2」などは、そのテーブルを使う機能を作るマイルストーン（[計画](plan.md)）。
Active Storage の3テーブルは、課題 4章「すべてのテーブルに作成日時・更新日時」に合わせ、標準にない日時の列を足している。
どのテーブルがどの DB にあるかは、[DB の一覧](architecture.md#db-の一覧) に書いてある。
主キーの `id` は `create_table` が自動で作る列。`db/schema.rb` には書かれない。
図には物理名・項目名・PK/FK（UK は一意）だけを書く。残りは、図の下の、テーブルごとの表に書く。列を変えたら、図と表の両方を直す。

表の列の見方：

- 必須：NOT NULL なら〇
- 制約：既定値と、必須以外の制約。文字数の上限は DB には付けず、モデルの検証で決める（ADR-0015）
- 一意制約：業務のテーブルだけ、表の下に書く。かっこの中が複数なら、その組み合わせで一意。主キーと、Rails や gem の標準のテーブル（Active Storage・Solid 系）の分は書かない

## 業務データ

```mermaid
erDiagram
  bentos ||--o{ daily_menus : "献立に載る"
  daily_menus ||--o{ orders : "注文される"
  users ||--o{ orders : "注文する"
  delivery_areas ||--o{ orders : "届け先"
  recurring_orders |o--o{ orders : "生成する（手動注文は NULL）"
  users ||--o{ recurring_orders : "曜日ごとに1件"
  delivery_areas ||--o{ recurring_orders : "届け先"
  orders ||--o| reviews : "1回だけ評価"
  bentos ||..o| active_storage_attachments : "画像1枚（外部キー制約なし）"
  active_storage_blobs ||--o{ active_storage_attachments : "ファイル"
  active_storage_blobs ||--o{ active_storage_variant_records : "縮小版"
  bentos["弁当 bentos"] {
    id ID PK
    name 弁当名
    description 説明
    bento_type 弁当タイプ
    price 価格
    on_sale 販売フラグ
    position 表示順
    created_at 作成日時
    updated_at 更新日時
  }
  daily_menus["日別献立 daily_menus（画面は M2）"] {
    id ID PK
    served_on 提供日
    bento_id 弁当 FK
    max_quantity 提供数上限
    created_at 作成日時
    updated_at 更新日時
  }
  orders["注文 orders（画面は M2）"] {
    id ID PK
    user_id 利用者 FK
    daily_menu_id 日別献立 FK
    quantity 個数
    delivery_area_id 配達エリア FK
    delivery_address 配達先住所
    unit_price 単価
    unit_discount 割引単価
    total_price 合計金額
    status ステータス
    recurring_order_id 生成元の定期注文設定 FK
    created_at 作成日時
    updated_at 更新日時
  }
  users["利用者 users（画面は M2）"] {
    id ID PK
    name 氏名
    email メールアドレス UK
    password_digest パスワード
    phone_number 電話番号
    created_at 作成日時
    updated_at 更新日時
  }
  recurring_orders["定期注文設定 recurring_orders（画面は M6）"] {
    id ID PK
    user_id 利用者 FK
    weekday 曜日
    bento_type 弁当タイプ
    quantity 個数
    delivery_area_id 配達エリア FK
    delivery_address 配達先住所
    active 有効フラグ
    created_at 作成日時
    updated_at 更新日時
  }
  delivery_areas["配達エリア delivery_areas"] {
    id ID PK
    name エリア名
    postal_code 郵便番号 UK
    active 有効フラグ
    created_at 作成日時
    updated_at 更新日時
  }
  reviews["評価 reviews（画面は M5）"] {
    id ID PK
    order_id 注文 FK
    rating 評価
    comment コメント
    created_at 作成日時
    updated_at 更新日時
  }
  admins["管理者 admins"] {
    id ID PK
    name 氏名
    email メールアドレス UK
    password_digest パスワード
    created_at 作成日時
    updated_at 更新日時
  }
  active_storage_attachments["画像の対応づけ active_storage_attachments（画面は M3）"] {
    id ID PK
    name 画像の呼び名
    record_type 相手のモデル名
    record_id 相手のid
    blob_id 画像ファイル FK
    created_at 作成日時
    updated_at 更新日時
  }
  active_storage_blobs["画像ファイルの情報 active_storage_blobs（画面は M3）"] {
    id ID PK
    key 保存先のキー UK
    filename ファイル名
    content_type 種類
    metadata 付加情報
    service_name 保存先の名前
    byte_size サイズ
    checksum チェックサム
    created_at 作成日時
    updated_at 更新日時
  }
  active_storage_variant_records["縮小した画像の記録 active_storage_variant_records（画面は M3）"] {
    id ID PK
    blob_id 元の画像ファイル FK
    variation_digest 縮小条件
    created_at 作成日時
    updated_at 更新日時
  }
```

### 列の一覧

#### 利用者 `users`（画面は M2）

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `name` | 氏名 | | string | 〇 | | |
| `email` | メールアドレス | UK | string | 〇 | | ログインIDとして使う |
| `password_digest` | パスワード | | string | 〇 | | ハッシュ化して保存する |
| `phone_number` | 電話番号 | | string | 〇 | | 配達時の連絡先 |
| `created_at` | 作成日時 | | timestamptz | 〇 | | |
| `updated_at` | 更新日時 | | timestamptz | 〇 | | |

一意制約：（メールアドレス）

#### 管理者 `admins`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `name` | 氏名 | | string | 〇 | | |
| `email` | メールアドレス | UK | string | 〇 | | |
| `password_digest` | パスワード | | string | 〇 | | ハッシュ化して保存する |
| `created_at` | 作成日時 | | timestamptz | 〇 | | |
| `updated_at` | 更新日時 | | timestamptz | 〇 | | |

一意制約：（メールアドレス）

#### 弁当 `bentos`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `name` | 弁当名 | | string | 〇 | | |
| `description` | 説明 | | text | | | |
| `bento_type` | 弁当タイプ | | string | 〇 | CHECK（4種類のどれか） | 和食／洋食／中華／ヘルシー |
| `price` | 価格 | | integer | 〇 | CHECK（0以上） | 税抜・1個あたり |
| `on_sale` | 販売フラグ | | boolean | 〇 | 既定 true | 非販売の弁当は利用者側に表示しない |
| `position` | 表示順 | | integer | 〇 | | |
| `created_at` | 作成日時 | | timestamptz | 〇 | | |
| `updated_at` | 更新日時 | | timestamptz | 〇 | | |

画像（1枚）の列はない。どの弁当にどの画像かは `active_storage_attachments` で持つ（[ADR-0009](adr/0009-store-images-on-disk.md)）。

#### 配達エリア `delivery_areas`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `name` | エリア名 | | string | 〇 | | 例：渋谷区神南一丁目 |
| `postal_code` | 郵便番号 | UK | string | 〇 | CHECK（数字7桁） | 7桁 |
| `active` | 有効フラグ | | boolean | 〇 | 既定 true | 無効のエリアは選択肢に出さない |
| `created_at` | 作成日時 | | timestamptz | 〇 | | |
| `updated_at` | 更新日時 | | timestamptz | 〇 | | |

一意制約：（郵便番号）

#### 日別献立 `daily_menus`（画面は M2）

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `served_on` | 提供日 | | date | 〇 | | |
| `bento_id` | 弁当 | FK | bigint | 〇 | | |
| `max_quantity` | 提供数上限 | | integer | 〇 | CHECK（0以上） | |
| `created_at` | 作成日時 | | timestamptz | 〇 | | |
| `updated_at` | 更新日時 | | timestamptz | 〇 | | |

一意制約：（提供日, 弁当）

#### 注文 `orders`（画面は M2）

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `user_id` | 利用者 | FK | bigint | 〇 | | |
| `daily_menu_id` | 日別献立 | FK | bigint | 〇 | | 提供日と弁当はここから辿る |
| `quantity` | 個数 | | integer | 〇 | CHECK（1〜3） | |
| `delivery_area_id` | 配達エリア | FK | bigint | 〇 | | |
| `delivery_address` | 配達先住所 | | string | 〇 | | 自由入力 |
| `unit_price` | 単価 | | integer | 〇 | | 注文時点の税抜価格の控え |
| `unit_discount` | 割引単価 | | integer | 〇 | | 注文時点の1個あたり割引額の控え |
| `total_price` | 合計金額 | | integer | 〇 | | 税込 |
| `status` | ステータス | | string | 〇 | 既定 ordered、CHECK（ordered・received・canceled） | 注文済／受取済／キャンセル済 |
| `recurring_order_id` | 生成元の定期注文設定 | FK | bigint | | | 値があれば定期注文由来。手動注文は NULL |
| `created_at` | 作成日時 | | timestamptz | 〇 | | |
| `updated_at` | 更新日時 | | timestamptz | 〇 | | |

一意制約：（生成元の定期注文設定, 日別献立）

#### 定期注文設定 `recurring_orders`（画面は M6）

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `user_id` | 利用者 | FK | bigint | 〇 | | |
| `weekday` | 曜日 | | integer | 〇 | CHECK（1〜5） | 月〜金のみ。1が月曜 |
| `bento_type` | 弁当タイプ | | string | 〇 | CHECK（4種類のどれか） | 和食／洋食／中華／ヘルシー。個別の弁当ではなくタイプを指す。実際の弁当は生成時にその日の献立から決まる（3-3） |
| `quantity` | 個数 | | integer | 〇 | CHECK（1〜3） | |
| `delivery_area_id` | 配達エリア | FK | bigint | 〇 | | |
| `delivery_address` | 配達先住所 | | string | 〇 | | |
| `active` | 有効フラグ | | boolean | 〇 | 既定 true | |
| `created_at` | 作成日時 | | timestamptz | 〇 | | |
| `updated_at` | 更新日時 | | timestamptz | 〇 | | |

一意制約：（利用者, 曜日）

#### 評価 `reviews`（画面は M5）

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `order_id` | 注文 | FK | bigint | 〇 | | 受取済みの注文1件につき1回だけ |
| `rating` | 評価 | | integer | 〇 | CHECK（1〜5） | |
| `comment` | コメント | | text | | | |
| `created_at` | 作成日時 | | timestamptz | 〇 | | |
| `updated_at` | 更新日時 | | timestamptz | 〇 | | |

一意制約：（注文）

#### 画像ファイルの情報 `active_storage_blobs`（画面は M3）

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `key` | 保存先のキー | UK | string | 〇 | | |
| `filename` | ファイル名 | | string | 〇 | | |
| `content_type` | 種類 | | string | | | |
| `metadata` | 付加情報 | | text | | | |
| `service_name` | 保存先の名前 | | string | 〇 | | |
| `byte_size` | サイズ | | bigint | 〇 | | |
| `checksum` | チェックサム | | string | | | |
| `created_at` | 作成日時 | | timestamptz | 〇 | | |
| `updated_at` | 更新日時 | | timestamptz | 〇 | | |

#### 画像の対応づけ `active_storage_attachments`（画面は M3）

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `name` | 画像の呼び名 | | string | 〇 | | |
| `record_type` | 相手のモデル名 | | string | 〇 | | |
| `record_id` | 相手のid | | bigint | 〇 | | 外部キー制約なし |
| `blob_id` | 画像ファイル | FK | bigint | 〇 | | |
| `created_at` | 作成日時 | | timestamptz | 〇 | | |
| `updated_at` | 更新日時 | | timestamptz | 〇 | | |

#### 縮小した画像の記録 `active_storage_variant_records`（画面は M3）

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `blob_id` | 元の画像ファイル | FK | bigint | 〇 | | |
| `variation_digest` | 縮小条件 | | string | 〇 | | |
| `created_at` | 作成日時 | | timestamptz | 〇 | | |
| `updated_at` | 更新日時 | | timestamptz | 〇 | | |

### テーブルを作った順番と、DB で守ること

外部キーは指す先のテーブルが先にないと張れないので、次の順に作った。

1. Active Storage の3テーブル（`bin/rails active_storage:install` でできたマイグレーションの日時を `t.timestamps` に変えた）
2. `users`
3. `daily_menus`
4. `recurring_orders`
5. `orders`
6. `reviews`

- 参照されている行の削除は、外部キー制約が止める（課題 3-7）
- 定期注文の二重生成は、（設定, 献立）の一意制約だけでは防ぎきれない。生成後に設定の弁当タイプを変えて再実行すると、同じ日の別の献立で2件目ができる。生成の処理でも、設定と提供日で既存の注文を探す（課題 3-3）
- 同じ提供日・同じ弁当タイプの献立を1件にする制限は、DB ではなくモデルの検証で守る（課題 2-3、4章で受験者の判断）。将来変わりうる業務ルールで、DB で守るには日別献立に弁当タイプの列を重ねて持つ必要があるため（ADR-0015 の考え方）。同時に登録されるとすり抜けうるが、登録するのは管理者だけなので許容する

## Rails の内部用（本番だけ、15テーブル）

本番では業務データと別の DB に置く。業務データのテーブルとはつながらない。追加した理由は [README](../README.md) に書いてある。
列は gem の標準のまま使う。変えると、gem の更新で動かなくなるおそれがあるため。
点線は、列の値で対応するが外部キー制約はない関連。日時の列は `timestamp`（UTC）のまま（ADR-0014）。

### Solid Queue（ジョブ、13テーブル）

`db/queue_schema.rb` から作成。DB は `hirudoki_production_queue`。

```mermaid
erDiagram
  solid_queue_batches ||--o{ solid_queue_batch_executions : "batch_id"
  solid_queue_jobs ||--o| solid_queue_batch_executions : "job_id"
  solid_queue_jobs ||--o| solid_queue_blocked_executions : "job_id"
  solid_queue_jobs ||--o| solid_queue_claimed_executions : "job_id"
  solid_queue_jobs ||--o| solid_queue_failed_executions : "job_id"
  solid_queue_jobs ||--o| solid_queue_ready_executions : "job_id"
  solid_queue_jobs ||--o| solid_queue_recurring_executions : "job_id"
  solid_queue_jobs ||--o| solid_queue_scheduled_executions : "job_id"
  solid_queue_processes |o..o{ solid_queue_claimed_executions : "process_id"
  solid_queue_batches |o..o{ solid_queue_jobs : "batch_id"
  solid_queue_recurring_tasks |o..o{ solid_queue_recurring_executions : "task_key"
  solid_queue_processes |o..o{ solid_queue_processes : "supervisor_id"
  solid_queue_blocked_executions["同時実行の制限で待機中 solid_queue_blocked_executions"] {
    id ID PK
    job_id ジョブ FK, UK
    queue_name キュー名
    priority 優先度
    concurrency_key 同時実行キー
    expires_at 期限
    created_at 作成日時
  }
  solid_queue_claimed_executions["実行中 solid_queue_claimed_executions"] {
    id ID PK
    job_id ジョブ FK, UK
    process_id プロセス
    created_at 作成日時
  }
  solid_queue_failed_executions["失敗 solid_queue_failed_executions"] {
    id ID PK
    job_id ジョブ FK, UK
    error エラー内容
    created_at 作成日時
  }
  solid_queue_jobs["ジョブ本体 solid_queue_jobs"] {
    id ID PK
    queue_name キュー名
    class_name クラス名
    arguments 引数
    priority 優先度
    active_job_id ActiveJobのID
    scheduled_at 実行予定日時
    finished_at 完了日時
    concurrency_key 同時実行キー
    created_at 作成日時
    updated_at 更新日時
    batch_id まとまり
  }
  solid_queue_pauses["止めているキュー solid_queue_pauses"] {
    id ID PK
    queue_name キュー名 UK
    created_at 作成日時
  }
  solid_queue_processes["動いているプロセス solid_queue_processes"] {
    id ID PK
    kind 種類
    last_heartbeat_at 最終応答日時
    supervisor_id 監視プロセス
    pid プロセス番号
    hostname ホスト名
    metadata 付加情報
    created_at 作成日時
    name 名前
  }
  solid_queue_ready_executions["実行待ち solid_queue_ready_executions"] {
    id ID PK
    job_id ジョブ FK, UK
    queue_name キュー名
    priority 優先度
    created_at 作成日時
  }
  solid_queue_recurring_executions["定期実行の記録 solid_queue_recurring_executions"] {
    id ID PK
    job_id ジョブ FK, UK
    task_key タスクのキー
    run_at 実行日時
    created_at 作成日時
  }
  solid_queue_recurring_tasks["定期実行の設定 solid_queue_recurring_tasks"] {
    id ID PK
    key キー UK
    schedule スケジュール
    command コマンド
    class_name クラス名
    arguments 引数
    queue_name キュー名
    priority 優先度
    static 設定ファイル由来フラグ
    description 説明
    created_at 作成日時
    updated_at 更新日時
  }
  solid_queue_scheduled_executions["予約済み solid_queue_scheduled_executions"] {
    id ID PK
    job_id ジョブ FK, UK
    queue_name キュー名
    priority 優先度
    scheduled_at 実行予定日時
    created_at 作成日時
  }
  solid_queue_semaphores["同時実行数の管理 solid_queue_semaphores"] {
    id ID PK
    key キー UK
    value 残り枠
    expires_at 期限
    created_at 作成日時
    updated_at 更新日時
  }
  solid_queue_batches["ジョブのまとまり solid_queue_batches"] {
    id ID PK
    active_job_batch_id まとまりの識別子 UK
    description 説明
    on_finish 終了時の処理
    on_success 成功時の処理
    on_failure 失敗時の処理
    metadata 付加情報
    total_jobs 全ジョブ数
    completed_jobs 完了ジョブ数
    failed_jobs 失敗ジョブ数
    enqueued_at 登録日時
    finished_at 完了日時
    failed_at 失敗日時
    created_at 作成日時
    updated_at 更新日時
  }
  solid_queue_batch_executions["まとまりの中の未完了ジョブ solid_queue_batch_executions"] {
    id ID PK
    job_id ジョブ FK, UK
    batch_id まとまり FK
    created_at 作成日時
  }
```

#### 同時実行の制限で待機中 `solid_queue_blocked_executions`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `job_id` | ジョブ | FK, UK | bigint | 〇 | | |
| `queue_name` | キュー名 | | string | 〇 | | |
| `priority` | 優先度 | | integer | 〇 | 既定 0 | |
| `concurrency_key` | 同時実行キー | | string | 〇 | | |
| `expires_at` | 期限 | | timestamp | 〇 | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |

#### 実行中 `solid_queue_claimed_executions`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `job_id` | ジョブ | FK, UK | bigint | 〇 | | |
| `process_id` | プロセス | | bigint | | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |

#### 失敗 `solid_queue_failed_executions`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `job_id` | ジョブ | FK, UK | bigint | 〇 | | |
| `error` | エラー内容 | | text | | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |

#### ジョブ本体 `solid_queue_jobs`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `queue_name` | キュー名 | | string | 〇 | | |
| `class_name` | クラス名 | | string | 〇 | | |
| `arguments` | 引数 | | text | | | |
| `priority` | 優先度 | | integer | 〇 | 既定 0 | |
| `active_job_id` | ActiveJobのID | | string | | | |
| `scheduled_at` | 実行予定日時 | | timestamp | | | |
| `finished_at` | 完了日時 | | timestamp | | | |
| `concurrency_key` | 同時実行キー | | string | | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |
| `updated_at` | 更新日時 | | timestamp | 〇 | | |
| `batch_id` | まとまり | | bigint | | | |

#### 止めているキュー `solid_queue_pauses`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `queue_name` | キュー名 | UK | string | 〇 | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |

#### 動いているプロセス `solid_queue_processes`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `kind` | 種類 | | string | 〇 | | |
| `last_heartbeat_at` | 最終応答日時 | | timestamp | 〇 | | |
| `supervisor_id` | 監視プロセス | | bigint | | | |
| `pid` | プロセス番号 | | integer | 〇 | | |
| `hostname` | ホスト名 | | string | | | |
| `metadata` | 付加情報 | | text | | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |
| `name` | 名前 | | string | 〇 | | |

#### 実行待ち `solid_queue_ready_executions`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `job_id` | ジョブ | FK, UK | bigint | 〇 | | |
| `queue_name` | キュー名 | | string | 〇 | | |
| `priority` | 優先度 | | integer | 〇 | 既定 0 | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |

#### 定期実行の記録 `solid_queue_recurring_executions`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `job_id` | ジョブ | FK, UK | bigint | 〇 | | |
| `task_key` | タスクのキー | | string | 〇 | | |
| `run_at` | 実行日時 | | timestamp | 〇 | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |

#### 定期実行の設定 `solid_queue_recurring_tasks`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `key` | キー | UK | string | 〇 | | |
| `schedule` | スケジュール | | string | 〇 | | |
| `command` | コマンド | | string | | 2048文字まで | |
| `class_name` | クラス名 | | string | | | |
| `arguments` | 引数 | | text | | | |
| `queue_name` | キュー名 | | string | | | |
| `priority` | 優先度 | | integer | | 既定 0 | |
| `static` | 設定ファイル由来フラグ | | boolean | 〇 | 既定 true | |
| `description` | 説明 | | text | | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |
| `updated_at` | 更新日時 | | timestamp | 〇 | | |

#### 予約済み `solid_queue_scheduled_executions`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `job_id` | ジョブ | FK, UK | bigint | 〇 | | |
| `queue_name` | キュー名 | | string | 〇 | | |
| `priority` | 優先度 | | integer | 〇 | 既定 0 | |
| `scheduled_at` | 実行予定日時 | | timestamp | 〇 | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |

#### 同時実行数の管理 `solid_queue_semaphores`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `key` | キー | UK | string | 〇 | | |
| `value` | 残り枠 | | integer | 〇 | 既定 1 | |
| `expires_at` | 期限 | | timestamp | 〇 | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |
| `updated_at` | 更新日時 | | timestamp | 〇 | | |

#### ジョブのまとまり `solid_queue_batches`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `active_job_batch_id` | まとまりの識別子 | UK | string | | | |
| `description` | 説明 | | string | | | |
| `on_finish` | 終了時の処理 | | text | | | |
| `on_success` | 成功時の処理 | | text | | | |
| `on_failure` | 失敗時の処理 | | text | | | |
| `metadata` | 付加情報 | | text | | | |
| `total_jobs` | 全ジョブ数 | | integer | 〇 | 既定 0 | |
| `completed_jobs` | 完了ジョブ数 | | integer | 〇 | 既定 0 | |
| `failed_jobs` | 失敗ジョブ数 | | integer | 〇 | 既定 0 | |
| `enqueued_at` | 登録日時 | | timestamp | | | |
| `finished_at` | 完了日時 | | timestamp | | | |
| `failed_at` | 失敗日時 | | timestamp | | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |
| `updated_at` | 更新日時 | | timestamp | 〇 | | |

#### まとまりの中の未完了ジョブ `solid_queue_batch_executions`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `job_id` | ジョブ | FK, UK | bigint | 〇 | | |
| `batch_id` | まとまり | FK | bigint | 〇 | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |

### Solid Cache・Solid Cable（キャッシュと画面のリアルタイム更新、各1テーブル）

`db/cache_schema.rb` と `db/cable_schema.rb` から作成。DB は `hirudoki_production_cache` と `hirudoki_production_cable`。

```mermaid
erDiagram
  solid_cache_entries["キャッシュ solid_cache_entries"] {
    id ID PK
    key キー
    value 値
    created_at 作成日時
    key_hash キーのハッシュ値 UK
    byte_size サイズ
  }
  solid_cable_messages["配信するメッセージ solid_cable_messages"] {
    id ID PK
    channel チャンネル
    payload 本文
    created_at 作成日時
    channel_hash チャンネルのハッシュ値
  }
```

#### キャッシュ `solid_cache_entries`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `key` | キー | | binary | 〇 | | |
| `value` | 値 | | binary | 〇 | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |
| `key_hash` | キーのハッシュ値 | UK | bigint | 〇 | | |
| `byte_size` | サイズ | | integer | 〇 | | |

#### 配信するメッセージ `solid_cable_messages`

| 物理名 | 項目名 | PK/FK | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|---|---|
| `id` | ID | PK | bigint | 〇 | | 主キー |
| `channel` | チャンネル | | binary | 〇 | | |
| `payload` | 本文 | | binary | 〇 | | |
| `created_at` | 作成日時 | | timestamp | 〇 | | |
| `channel_hash` | チャンネルのハッシュ値 | | bigint | 〇 | | |

## Rails がどの DB にも自動で作るテーブル

| テーブル | 役割 |
|---|---|
| `schema_migrations` | 実行済みのマイグレーションの番号を記録する。`db:migrate` が未実行の分だけを流せるのはこのため |
| `ar_internal_metadata` | どの環境（本番・開発など）の DB かなどを記録する。本番の DB を誤って消す操作を止めるのに使う |

どちらも `id` を持たず、`schema.rb` にも出ない。
