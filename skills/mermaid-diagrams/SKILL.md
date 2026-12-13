---
name: mermaid-diagrams
description: Mermaid の図や Markdown の mermaid ブロックを作成・編集し、描画を確認するときに使う。
---

# Mermaid

Mermaid はテキストから図を生成する。GitHub の ```` ```mermaid ```` フェンスがそのまま描画されるため
README/Issue/PR との相性がよい。CLI の `mmdc` で SVG/PNG/PDF に、`mermaid-ascii` で ASCII にできる。

- **記法（文法）**: [`references/syntax.md`](references/syntax.md)
- **コピー用の雛形と索引**: [`references/templates.md`](references/templates.md)（実体は `templates/`）

雛形を編集したら `mmdc -i in.mmd -o out.svg` で描画し、文字の欠け、矢印の向き、線の重なりを確認する。
提出形式が異なるときはその形式でも確認する。

## インストール

```sh
npm install -g @mermaid-js/mermaid-cli     # mmdc
mmdc --version

# ASCII 表示（Go 製・brew には未収録）
GOBIN=/opt/homebrew/bin go install github.com/AlexanderGrooff/mermaid-ascii@latest
```

> `mmdc` は puppeteer 経由で Chromium を使う。初回にダウンロードが走る。

## CLI 早見表（mmdc）

```sh
mmdc -i in.mmd -o out.svg
mmdc -i in.mmd -o out.png -b white -s 2
```

| 目的 | フラグ |
| --- | --- |
| 入力 / 出力 | `-i, --input` / `-o, --output`（`.svg` `.png` `.pdf` `.md`、`-` で stdin/stdout） |
| 形式 | `-e, --outputFormat svg\|png\|pdf`（未指定なら拡張子から） |
| テーマ | `-t, --theme default\|forest\|dark\|neutral` |
| 背景 | `-b, --backgroundColor white\|transparent\|#F0F0F0` |
| 倍率 | `-s, --scale 2` |
| ページ寸法 | `-w, --width` / `-H, --height`（既定 800×600） |
| 設定 JSON | `-c, --configFile`（mermaid の `initialize` 相当） |
| CSS | `-C, --cssFile` |
| Markdown 入出力 | `-i doc.md` で ```` ```mermaid ```` を抽出、`-o out.md` で書き戻し、`-a` で成果物パス |
| 並列数 | `-j, --jobs` |
| puppeteer 設定 | `-p, --puppeteerConfigFile` |
| アイコン | `--iconPacks @iconify-json/logos` など |
| 静音 | `-q, --quiet` |

## CLI 早見表（mermaid-ascii）

```sh
mermaid-ascii -f in.mmd                  # Unicode ボックス
mermaid-ascii -f in.mmd --ascii          # 純 ASCII（+ - | >）
mermaid-ascii -f in.mmd -x 2 -y 1 -p 0   # 余白を詰めて幅を小さく
cat in.mmd | mermaid-ascii               # stdin
mermaid-ascii web --port 3001            # Web UI
```

| フラグ | 意味 |
| --- | --- |
| `-f, --file` | 入力ファイル（`-` で stdin） |
| `-a, --ascii` | 拡張文字を使わない（純 ASCII） |
| `-x, --paddingX` | ノード間の水平余白（既定 5） |
| `-y, --paddingY` | ノード間の垂直余白（既定 5） |
| `-p, --borderPadding` | ボックス内の余白（既定 1） |
| `--max-width` | 最大幅（`auto` か数値。環境により効きが弱い） |
| `-c, --coords` | 座標表示 |

> `mermaid-ascii` の対応は限定的（flowchart/graph、sequenceDiagram など）。subgraph・スタイル・
> 一部の shape は無視される。複雑な図は mmdc で画像化した方が確実。

## 落とし穴

- `mmdc` は Chromium を起動するため遅い。watch 的に使うなら呼び出し回数を抑える
- ノード/エッジのラベルに `()` `[]` `,` などを含めるときは引用符で囲む（`A["a, b"]`）
- 複数行は `A["1行目<br/>2行目"]`
- `mermaid-ascii` は subgraph・スタイル・一部 shape を無視する
- init ディレクティブは行頭 `%%{init: ...}%%`（`%%` のコメントと混同しやすい）
