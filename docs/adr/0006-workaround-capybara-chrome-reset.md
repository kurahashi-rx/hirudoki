# 0006. Capybara のセッションリセットが Chrome 158 以降で失敗する問題を、テスト側で回避する

## ステータス

承認済み（2026-12-14）
Capybara の修正版が出たら、回避策を消してこの ADR を「廃止」にする。

## コンテキスト

システムスペック（ブラウザを使うテスト）を Capybara＋Selenium＋Chrome で動かしている。
Capybara 3.40.0 は、テストのたびにブラウザの状態をリセットする。その際、CDP（Chrome を外から操作する仕組み）の
`Storage.clearDataForOrigin` に origin `"*"`（全サイト）を渡す。
Chrome 158 以降はこれを `invalid argument: * is not a valid URL` として拒否するため、リセットが失敗する。

- 手元（Chrome 159）でも、GitHub Actions（最新の Chrome）でも同じように失敗する
- リセットが失敗すると Cookie が消えず、次のテストがログインしたまま始まる。ログインを扱う本課題では、テスト結果が信用できなくなる
- 2026-12 時点で、Capybara の修正版は出ていない（teamcapybara/capybara#2865）

## 検討した案

| 案 | 良い点 | 採用しない理由 |
|---|---|---|
| テスト側で `"*"` の代わりの消し方に差し替える | 修正版が出るまでの影響を、テストの設定1ファイルに閉じ込められる | ―（採用） |
| Chrome を 157 以前に固定する | コードを変えずに済む | 手元と CI の両方で固定が要る。古いブラウザを使い続けることになる |
| システムスペックをすべて rack_test（ブラウザなし）で動かす | Chrome に依存しない | JavaScript（Turbo・Stimulus）を使う画面をテストできない |
| Capybara の修正版を待つ | 何もしなくてよい | いつ出るか分からず、その間テストが通らない |

## 決定

`spec/support/capybara_chrome_reset.rb` で、Capybara の Chrome 用ドライバの `execute_cdp` に、`Module#prepend` で処理を差し込む。
origin が `"*"` の `Storage.clearDataForOrigin` が送られたときだけ、次のように置き換える。

- Cookie：`Network.clearBrowserCookies` で消す
- それ以外の保存領域（localStorage など）：テスト用サーバーの origin を指定して消す

それ以外の命令は、そのまま元の処理に渡す。
同じ問題に対して、Redmine も同じ方法で回避している。

## 結果

- 手元でも CI でも、システムスペックが通る
- Capybara の内部の動き（メソッド名・引数）に依存するので、Capybara を上げたときに壊れる可能性がある。上げたときはこのファイルを最初に確認する
- 修正版が出たら、ファイルを消すだけで元に戻せる
- 同じ回避策を app-factory の雛形（`lines/bootstrap/files/spec/support/`）にも入れ、次のアプリでは最初から入るようにした
