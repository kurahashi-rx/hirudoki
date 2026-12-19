# 0012. 本番の DB パスワードは Rails credentials に保存する

## ステータス

承認済み（2026-12-19）

## コンテキスト

本番の PostgreSQL にはパスワードが要る（0008）。アプリと DB の両方のコンテナに、Kamal が環境変数で渡す。
`.kamal/secrets` は git で管理するので、値は書かずに、取り出し方だけを書く。
一人で開発し、手元の PC からデプロイする。

## 検討した案

| 案 | 良い点 | 採用しない理由 |
|---|---|---|
| Rails credentials | 追加のツールが要らない。守る鍵は `master.key` だけ。暗号化して git に残る | ―（採用） |
| git で管理しない別ファイル | 仕組みが一番単純 | 平文で置く。守るファイルが増え、PC が壊れると失う |
| シェルの環境変数 | プロジェクトにファイルを増やさない | デプロイのたびに設定が要る。`.bashrc` に書くと別ファイルと変わらない |
| パスワードマネージャー（Kamal の adapter） | 平文が手元に残らない | CLI の導入とサインインが要り、契約が要る場合もある |
| AWS Secrets Manager | AWS で管理と監査ができる | AWS CLI と IAM の鍵の管理が増え、料金もかかる |

## 決定

- credentials の `kamal.db_password` に保存する
- `.kamal/secrets` で `bin/rails credentials:fetch kamal.db_password` を使って取り出し、アプリには `HIRUDOKI_DATABASE_PASSWORD`、DB のコンテナには `POSTGRES_PASSWORD` として渡す

## 結果

- `master.key` が漏れると、DB のパスワードも読まれる
- `master.key` を失うと credentials を復号できないので、控えを PC の外（パスワードマネージャーなど）に置く
- DB のコンテナは、データ用のボリュームが空のときにだけ `POSTGRES_PASSWORD` を設定する。あとからパスワードを変えるときは、DB 側でも `ALTER ROLE` で変える
