# skills

自分で作成した Agent Skill をまとめて管理するリポジトリ。

配布・配備は [APM (Agent Package Manager)](https://microsoft.github.io/apm/) で行う。
実体はこのリポジトリの `skills/<name>/` に置き、`apm install` で各エージェントの
スキル探索ディレクトリへ展開する（APM はコピー配備。git ref を `~/.apm/apm.lock.yaml` に固定する）。

## スキル一覧

| スキル | 説明 |
| --- | --- |
| `diagram-tool-choice` | 図を描く前に d2 / Mermaid を判断軸の表で選び、対応するスキルへ誘導する |
| `d2-diagrams` | d2 の CLI、レイアウトエンジン（dagre/elk/tala）、記法、テンプレート |
| `mermaid-diagrams` | Mermaid の CLI（mmdc / mermaid-ascii）、記法、テンプレート |
| `opencode-model-switch` | 走行中セッションのモデル／thinking variant を opencode API で一括切替（クレジット切れ対応） |
| `skill-authoring` | 個人用スキルを作成・更新し、APM で配備する |
| `voice-check` | 日本語の音声入力を校正し、誤認識の疑いがあれば実行前に確認する |

`diagram-tool-choice` から `d2-diagrams` / `mermaid-diagrams` に分岐する 3 点セットで使う。

## セットアップ（APM）

```sh
brew install apm
```

このリポジトリのスキルをグローバルへ展開する。

```sh
apm install -g --target agent-skills 81ueman/skills
```

- `~/.agents/skills/<name>/` に実体がコピーされる（`agent-skills` は Agent Skills 標準の共有ディレクトリ）
- OpenCode は `~/.agents/skills/`（互換）・`~/.config/opencode/skills/`（ネイティブ）・`~/.claude/skills/` を探索するため、`agent-skills` だけで認識される
- Claude Code など他のハーネスにも配る場合は target を足す（例: `--target agent-skills,claude`）
- グローバル側の台帳は `~/.apm/apm.yml` と `~/.apm/apm.lock.yaml`

更新（push 済みの最新を取り込む）:

```sh
apm update -g 81ueman/skills
```

## 他リポジトリが実体を持つスキル

プロダクト側のリポジトリが正本のスキルも、そのリポジトリの APM パッケージとして
別途 install する。クロスリポジトリの symlink はコミットしない方針を維持する。

| スキル | 実体 | 展開 |
| --- | --- | --- |
| `agent-worker` | `relay` リポジトリの `skills/agent-worker/` | `apm install -g --target agent-skills 81ueman/relay` |
| `parallel-worktrees` | `relay` リポジトリの `skills/parallel-worktrees/` | `apm install -g --target agent-skills 81ueman/relay` |

## 外部からインストールしたスキルとの違い

`~/.agents/skills/` には外部リポジトリから導入したスキルも同居している。それらは
`npx skills` と `~/.agents/.skill-lock.json` が管理し、更新はインストール元に従う。
APM が管理するのは `~/.apm/apm.yml` に載ったスキル（自分で作成したもの＋relay）だけ。

## 手順書

新しいスキルの作り方は [skills/skill-authoring/](skills/skill-authoring/SKILL.md) を参照。
