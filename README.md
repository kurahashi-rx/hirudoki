# ひるどき

お昼のお弁当を注文できる、日替わり弁当宅配サイト。

- 今の構成：[docs/architecture.md](docs/architecture.md)
- 設計判断の理由：[docs/adr/](docs/adr/README.md)
- 機能ごとの仕様：[docs/specs/](docs/specs/usecases.md)
- ER 図：[docs/er.md](docs/er.md)
- 画面一覧：[docs/screens.md](docs/screens.md)
- 計画と進め方：[docs/plan.md](docs/plan.md)
- 作業ログ：[docs/worklog.md](docs/worklog.md)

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
