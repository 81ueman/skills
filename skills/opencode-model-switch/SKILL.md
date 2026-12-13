---
name: opencode-model-switch
description: OpenCode のセッションや worker のモデル、プロバイダ、thinking の強さを切り替える依頼に使う。
---

# OpenCode のモデル切り替え

既存セッションと新規セッションの既定値は別々に扱う。依頼された範囲だけを変更する。

## 対象の確認

```sh
switcher="$HOME/.agents/skills/opencode-model-switch/scripts/opencode-switch-model.sh"
bash "$switcher" --list
opencode models
opencode api GET /api/model
```

- 対象の ID を照合し、`opencode api GET "/api/session/$sid"` で変更前のモデルを控える。
- `insufficient credits` は残高不足を示す。`Unauthorized` の場合は認証と権限を確認する。
- 切り替え先の動作確認には、利用を許可された候補に限り
  `opencode run -m "$provider/$model" 'Reply with exactly: PONG'` を使う。
- thinking は対象モデルの `variants` から選ぶ。Opus でレビューする場合は
  `--variant high` または `--variant xhigh` を明示する。対応していなければその旨を伝える。

## 既存セッション

[切り替えスクリプト](scripts/opencode-switch-model.sh) に対象を指定する。
以下の変数には確認済みの値を入れる。

```sh
bash "$switcher" --model "$provider/$model" "$sid"
opencode api GET "/api/session/$sid"
```

複数なら ID を列挙する。Relay の worker 名で指定する場合は、対象の DB を
`--relay-db "$db"` で明示し、`--relay-workers` の後に名前を並べる。
`--all-live` は全稼働 worker が対象と明示された場合に限る。

API を直接使う場合は `POST /api/session/{sessionID}/model` に
`{"model":{"providerID":"<provider>","id":"<model>"}}` を送る。
`id` にはプロバイダ名を含めない。必要なら `model.variant` も指定する。

各セッションの GET 結果で `providerID`、`id`、指定した `variant` を照合する。
切り替えと停止した作業の再開は別の操作。再開も依頼された場合は
`relay next --worker <id>` で担当と状態を確認する。担当が違う場合は報告し、DB を直接書き換えない。

## 新規セッションの既定値

変更を依頼された場合だけ `~/.config/opencode/opencode.jsonc` をバックアップし、
`model` に `provider/model` を設定する。新規セッションで設定を確認する。
