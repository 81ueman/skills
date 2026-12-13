#!/usr/bin/env bash
# 新しい Agent Skill の雛形を管理リポジトリに作成する。
#
# 使い方:
#   new-skill.sh <skill-name>
#
# 配備は APM が行う（commit/push 後に `apm update -g 81ueman/skills`）。

set -euo pipefail

usage() {
  echo "usage: $(basename "$0") <skill-name>" >&2
  exit 1
}

name="${1:-}"
[ -n "$name" ] || usage

if ! printf '%s' "$name" | grep -Eq '^[a-z][a-z0-9._-]*$'; then
  echo "error: スキル名は ^[a-z][a-z0-9._-]*$ にしてください: $name" >&2
  exit 1
fi

repo="$HOME/ghq/github.com/81ueman/skills"
dest="$repo/skills/$name"
template="$repo/skills/skill-authoring/templates/skill-template.md"

if [ ! -d "$repo/.git" ] && [ ! -f "$repo/.git" ]; then
  echo "error: 管理リポジトリがありません: $repo" >&2
  exit 1
fi
if [ -e "$dest" ]; then
  echo "error: 既に存在します: $dest" >&2
  exit 1
fi
if [ ! -f "$template" ]; then
  echo "error: 雛形が見つかりません: $template" >&2
  exit 1
fi

mkdir -p "$dest"
sed "s/^name: .*/name: $name/" "$template" > "$dest/SKILL.md"

echo "created : $dest/SKILL.md"
echo
echo "README.md の一覧を更新し、skill-authoring の配備手順に従ってください。"
