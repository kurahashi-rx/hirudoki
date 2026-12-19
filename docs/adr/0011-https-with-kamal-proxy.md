# 0011. サブドメインで公開し、HTTPS は kamal-proxy の Let's Encrypt で終端する

## ステータス

承認済み（2026-12-19）

## コンテキスト

稼働環境の URL を提出する。利用者はパスワード・電話番号・住所を入力するので、HTTPS にする。
ドメインは Cloudflare で取得したものがある。
以前、Lightsail＋Cloudflare Tunnel で Rails を公開したとき、Turbo・Stimulus が正しく動かなかった（原因は未特定、0002）。

## 検討した案

| 案 | 良い点 | 採用しない理由 |
|---|---|---|
| DNS のみ＋kamal-proxy の Let's Encrypt | Kamal の標準の設定で済む。ブラウザとサーバーの間に何も挟まらず、原因を切り分けやすい | ―（採用） |
| Cloudflare のプロキシを通す（Full (strict)） | サーバーの IP を隠せる。キャッシュや攻撃の防御が使える | 設定が Cloudflare と Kamal の2か所に分かれる。今の規模では利点が小さい |
| Cloudflare Tunnel | 受信ポートを開けずに済む | 以前うまく動かなかった。コンテナが1つ増える |
| HTTP のみ | 設定が要らない | パスワードが暗号化されずに流れる |

## 決定

- URL は `hirudoki.<取得済みのドメイン>` にする
- Cloudflare の DNS に、静的 IP を指す A レコードを「DNS のみ」で登録する
- `config/deploy.yml` の `proxy` で `ssl: true` とドメインを指定し、`production.rb` で `assume_ssl`・`force_ssl` を有効にする

## 結果

- Lightsail のファイアウォールで 80 と 443 を開ける。証明書の取得と更新は kamal-proxy が行う
- サーバーの IP は公開される。攻撃の防御が必要になったら、Cloudflare のプロキシを有効にすることを検討する
- kamal-proxy で証明書を自動取得できるのは、Web サーバーが1台の構成だけ
