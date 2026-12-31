---
name: feature-design
description: 機能開発の STEP1。ルール・作るもの・テストを1ファイル（docs/specs/<機能>.md）に設計する
argument-hint: "[機能名] [範囲]"
disable-model-invocation: true
---

# STEP1：機能の設計

対象：`docs/specs/$0.md`（前からあるフォルダなら `docs/specs/$0/spec.md`）（引数の全体：$ARGUMENTS）。機能名がないときは、`docs/features.md` の「作る順番」から次の候補を挙げて聞く。

## 読むもの

- `docs/requirements/`（全部。決まりは別の章にも散らばっている）。手元になければ、始めずに知らせる
- `docs/features.md`（今回の範囲）、`docs/development-flow.md`（古い仕様書の扱い）、`docs/specs/_template.md`（書式）
- `docs/specs/usecases.md`、`docs/specs/common.md`、`docs/er.md`、`docs/wireframes/`、関係する ADR
- 似た機能のコードとスペック

## やること

1. 画面を確かめる
   - 配置と行き来は `docs/wireframes/all-screens.html` が正。
   - まとまりごとの詳細（`docs/wireframes/<まとまり>.html`）があれば、そちらが正
   - 状態が多い画面なのに詳細がなければ、先に描いて確認をもらう（まとまりごとに1回）
   - 画面の行き来が変わるときは、画面遷移図も直す
2. ひな形から設計を書く
   - 「〜できない」場合と、境目の値（ちょうど通る値、ちょうど弾く値）を必ず書く
   - 今ある機能と同じ形なら「配達エリアと同じ」のように1行で済ませる。料金計算のような難所だけ厚く書く
   - 要件にも資料にもないことは決めずに、おすすめと理由を付けて聞く
3. 全体で決めたものを変えるとき
   - テーブルは、変更と理由を「作るもの」に書く。`docs/er.md` は実装のマイグレーションと同じコミットで直す
   - `docs/features.md` には、今回の画面の URL と処理を入れる。状態は「予定」のまま
4. 要件との突き合わせ
   - `.claude/skills/check-requirements/SKILL.md` のとおり、要件と突き合わせる。
   - 明らかな食い違いと漏れは直す。

コードには手を付けない。

## 止まる（確認はこの1回）

次だけを見せて、返事を待つ。設計の中身は繰り返さない。

- 決めてほしいこと（1つずつ答えられる形で）
- 要件に根拠がないルールと、特に見てほしい判断（合わせて3つくらい）
- 突き合わせで直した所と、解釈が分かれる所

## OK が出たら

設計と、一緒に直した資料だけをコミットする（push はしない）。次のコマンド `/feature-build $0` を伝える。
