---
name: d2-diagrams
description: D2 で構成図を作成・編集し、画像や ASCII にレンダリングするときに使う。
---

# D2（Terrastruct D2）

D2 は宣言的な図言語。ノードとコンテナをテキストで書き、`d2` CLI で SVG/PNG/ASCII に描画する。
インフラ/ネットワーク構成やネストの深い図に強く、レイアウトエンジンを差し替えられる。

- **記法（文法）**: [`references/syntax.md`](references/syntax.md)
- **レイアウトエンジンの選び方**: [`references/layout-engines.md`](references/layout-engines.md)
- **コピー用の雛形と索引**: [`references/templates.md`](references/templates.md)（実体は `templates/`）

雛形を編集したら `d2 --layout elk in.d2 out.svg` で描画し、文字の欠け、矢印の向き、線の重なりを確認する。
提出形式が異なるときはその形式でも確認する。

## インストール

```sh
brew install d2          # macOS
d2 --version
brew install chafa       # 併用すると PNG をターミナル内に描画できる
```

## CLI 早見表

```sh
d2 file.d2                 # 省略時は file.svg
d2 file.d2 out.png         # svg / png / pdf / pptx / gif / txt
d2 --layout elk file.d2 out.svg
d2 -w file.d2 out.svg      # watch（保存でライブ再描画、ブラウザを開く）
d2 --browser 0 -w file.d2 out.svg   # ブラウザを開かず watch
```

| 目的 | コマンド |
| --- | --- |
| レンダリング | `d2 [flags] in.d2 out.{svg,png,pdf,pptx,gif,txt}` |
| 標準入出力 | `d2 in.d2 -`（`-` は stdin/stdout） |
| 形式を明示 | `d2 in.d2 --stdout-format png - > out.png` |
| ASCII 出力 | `d2 --stdout-format ascii --ascii-mode extended in.d2 -` |
| レイアウト | `--layout dagre\|elk\|tala` |
| テーマ | `-t <id>`（一覧 `d2 themes`） |
| 余白 | `--pad 100`（0 で詰める） |
| 手書き風 | `-s` / `--sketch` |
| 拡大縮小 | `--scale 0.5` |
| アニメ | `--animate-interval 1000`（SVG/GIF） |
| 校正 | `d2 --check in.d2` |
| 整形 | `d2 fmt in.d2 ...` |
| 構文検査 | `d2 validate in.d2`（構文のみ。shape 名の妥当性は描画で分かる） |
| レイアウト情報 | `d2 layout` / `d2 layout elk` |
| プレイグラウンド | `d2 play in.d2` |

## 落とし穴

- `d2 validate` は構文しか見ない。未知の `shape` 名は**描画時に**エラーになる
- 出力パスを省略すると `.svg`。`--stdout-format` は `-` と併用する
- watch は既定でブラウザを開く。開きたくないなら `--browser 0`
- 変数は `$name` ではなく `vars: { name: ... }` + `${name}`
- `image` shape は `icon` が必須で、ホスト型アイコンは要ネットワーク
- レイアウト専用属性は未対応エンジンで**コンパイルエラー**になる（shape への `near`・`top`/`left` は dagre/elk で失敗、祖先→子孫は dagre で失敗）。コンテナごとの `direction` は dagre/elk で**無言で無視**される。`d2 validate` も `--check` も検出しない（`--check` は既定 dagre で評価するので `--check --layout tala` と合わせる）
- 大きい図は `--pad`・`--scale` で調整（PNG は 32768px 上限）。ただし **ASCII には `--pad`/`--scale`/`--ascii-mode` のいずれも寸法を変えない**
- `tala` は 100 ノード前後で配線の作業上限に達し**失敗**することがある（`work limit exceeded`。上限を上げるフラグはない）。大きい図は dagre/elk
