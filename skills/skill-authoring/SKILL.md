---
name: skill-authoring
description: 個人用のグローバルスキルを追加・更新し、81ueman/skills から APM で配備するときに使う。
---

# 個人用スキルの管理

正本は `~/ghq/github.com/81ueman/skills`。プロジェクト固有のスキルはそのリポジトリで管理する。
配備済みの `~/.agents/skills/` や外部スキルのロックファイルは直接編集しない。

## 追加・更新

1. 管理リポジトリで既存のスキルを探す。新規なら `~/.agents/skills/` と
   `~/.agents/.skill-lock.json` も調べ、外部スキルや Relay と名前が重ならないようにする。
2. 新規の場合のみ、管理リポジトリのルートで
   `bash skills/skill-authoring/scripts/new-skill.sh <name>` を実行する。
3. `skills/<name>/SKILL.md` の YAML の `name` をディレクトリ名に合わせる。
   `description` は何を頼まれたときに使うかを一文で書く。
   本文には固有の判断や手順を残し、詳しい記法や例は必要に応じて `references/` に置く。
4. README の一覧、リンク、実行例を確認する。似た依頼でも別のスキルを使う場合と区別できるか試す。

## 配備

変更したファイルだけをコミットし、配布元に反映してから
`apm update -g 81ueman/skills` を実行する。初回は管理リポジトリの README を参照する。
正本と `~/.agents/skills/<name>/` を比較し、新しいセッションで名前と説明を確認する。
