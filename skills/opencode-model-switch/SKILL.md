---
name: opencode-model-switch
description: 動いている opencode のセッション／worker のモデル（プロバイダ）を、opencode のローカル HTTP API で切り替える。プロバイダのクレジット切れ（insufficient credits）や Unauthorized で worker が止まったとき、既定モデルを変えて既存セッションにも反映したいとき、Opus 等のレビュアーに thinking high/xhigh を指定したいときに使う。「モデル切り替えて」「クレジット切れた」「ほかの deepseek に変えて」「opus にレビューさせて thinking high」などで使う。
---

# opencode のモデル切り替え（opencode-model-switch）

走っている opencode セッションの使用モデルを、**セッションを再起動せずに**
ローカル HTTP API 経由で差し替える手順。

## なぜ API 経由か

- `~/.config/opencode/opencode.jsonc` の `"model"` は **新規セッションの既定値**。
  すでに起動中の TUI は起動時のモデルを握り続けるので、config を直しても
  走っている worker は古い（クレジット切れの）プロバイダのまま。
- `herdr agent prompt` でプロンプトを送っても、セッションのモデルは変わらない。
- モデル変更は `POST /api/session/{sessionID}/model` がセッション単位で行う。
- TUI からは `/models` で選ぶのと同じ操作。API なら多数の worker を一括で直せる。

## 0. クレジット切れの見分け方

worker の pane 出力に次が出ていたら、そのプロバイダは枯渇している。

```
Build · DeepSeek V4.1 Flash Command Code      ← まだ古い provider を握っている
Error: You have insufficient credits to make this request.
Error: Unauthorized
```

pane の出力はこう読む（`pane read` の最終行に出る）。

```sh
herdr pane read wC8:p1 | grep -oE 'Build · [A-Za-z0-9 .]+' | tail -1
```

## 1. どのモデルが生きているか実測する

候補を1つずつ叩いて `PONG` が返るか確認する。**推測しない**。

```sh
for m in commandcode/deepseek-v4.1-flash opencode-go/deepseek-v4.1-flash codebuddy/deepseek-v4.1-flash; do
  printf '%-42s ' "$m"
  opencode run -m "$m" 'Reply with exactly: PONG' 2>&1 | tail -3 | tr '\n' ' '
  echo
done
```

- `PONG` → 生きている
- `insufficient credits` → 枯渇
- `Unauthorized` → API キー未設定（例: `OLLAMA_API_KEY` が env に無い）
- `zsh: command not found: timeout` → macOS に `timeout` が無い。素で実行して
  各プロバイダのタイムアウトに任せる（`gtimeout` があるならそれを使う）

利用可能なモデル一覧:

```sh
opencode models
opencode api GET /api/model | python3 -c "import json,sys;[print(m['providerID']+'/'+m['id']) for m in json.load(sys.stdin)['data']]"
```

## 2. 既定モデルを差し替える（任意）

新規セッションの既定を変えるなら `~/.config/opencode/opencode.jsonc` の
`"model"` を書き換える。**走っているセッションには効かない**が、次に spawn
する worker には効く。バックアップを取ってから編集し、値が JSON として
妥当か確認する。

```sh
cp ~/.config/opencode/opencode.jsonc ~/.config/opencode/opencode.jsonc.bak-$(date +%Y%m%d-%H%M%S)
# "model": "opencode-go/deepseek-v4.1-flash" のように書き換える
opencode run 'Reply with exactly: DEFAULT-OK'   # 既定が効いているか確認
```

## 3. 走っているセッションを切り替える

opencode は常駐サーバ（`opencode serve --service`）を持ち、`opencode api` は
そのサーバへ HTTP を投げる。セッション ID を集めて一括で切り替える。

### 3.1 セッション一覧

```sh
opencode api GET /api/session | python3 -c "
import json,sys
for x in json.load(sys.stdin)['data']:
    print(x['id'], '|', (x.get('title') or '')[:60])
"
```

relay が把握している worker のセッション ID は SQLite にある。

```sh
sqlite3 .relay/state.db "select id, session_id, role from workers where retired_at is null and session_id != '';"
```

### 3.2 切り替え

ボディは `Model.Ref`（`id` と `providerID` が必須）。

- `providerID` … プロバイダ名（`opencode-go` など）
- `id` … **プロバイダ接頭辞を含まない**モデル ID（`deepseek-v4.1-flash`）

```sh
opencode api POST "/api/session/<SID>/model" \
  -d '{"model":{"id":"deepseek-v4.1-flash","providerID":"opencode-go"}}'
```

**アンチパターン**: `"id":"opencode-go/deepseek-v4.1-flash"` のように接頭辞付きを
`id` に入れると、`providerID` と二重連結されて
`opencode-go/opencode-go/deepseek-v4.1-flash` になる（リクエストは通るが不正）。
必ず `id` は接頭辞なしにする。

### 3.3 確認

```sh
opencode api GET "/api/session/<SID>" | python3 -c "
import json,sys
d=json.load(sys.stdin)['data']; m=d.get('model') or {}
print(m.get('providerID'),'/',m.get('id'),' outcome=',d.get('outcome'))
"
```

`providerID / id` が意図どおりなら成功。`outcome: failed` は直前のターンが
失敗した印で、切り替え後のターンが成功すれば解消する。

### 3.4 一括スクリプト

このスキルには一括切り替えスクリプトが同梱されている。

```sh
~/.agents/skills/opencode-model-switch/scripts/opencode-switch-model.sh --list
~/.agents/skills/opencode-model-switch/scripts/opencode-switch-model.sh \
  --model opencode-go/deepseek-v4.1-flash --all-live
~/.agents/skills/opencode-model-switch/scripts/opencode-switch-model.sh \
  --model opencode-go/deepseek-v4.1-flash --relay-workers ish540-s1 ish660-impl
~/.agents/skills/opencode-model-switch/scripts/opencode-switch-model.sh \
  --model opencode-go/claude-haiku-5-5 --variant high ses_abc
```

- `--all-live` … 現在の `.relay/state.db` の未 retire worker 全員
- `--relay-workers <id...>` … worker 名で指定
- `--relay-db <path>` … DB を明示（既定は CWD の `.relay/state.db`）
- 切替後に `GET /api/session/<SID>` で実際の `providerID / id` を表示する

手で叩く場合の形:
switch () {
  sid="$1"; name="$2"
  printf '%-16s ' "$name"
  opencode api POST "/api/session/$sid/model" \
    -d '{"model":{"id":"deepseek-v4.1-flash","providerID":"opencode-go"}}' >/dev/null 2>&1
  opencode api GET "/api/session/$sid" | python3 -c "
import json,sys
d=json.load(sys.stdin)['data']; m=d.get('model') or {}
print('->', m.get('providerID'),'/',m.get('id'))
"
}
switch ses_xxx ish743-impl
switch ses_yyy ish670-fix
```

## 4. thinking レベル（variant）の指定

thinking の強さは `Model.Ref.variant` で指定する。値はモデルごとに違う
（`opencode api GET /api/model` の `variants` を見る）。

```sh
opencode api POST "/api/session/<SID>/model" \
  -d '{"model":{"id":"<modelID>","providerID":"<provider>","variant":"high"}}'
```

- 例: `opencode-go/glm-5.3` は `["low","high","max"]`
- 例: `opencode-go/claude-haiku-5-5` は `["none","low","medium","high","xhigh","max"]`
- Opus 系でレビューさせる場合も同じ形（`"variant":"high"` or `"xhigh"`）。

**Opus レビュアーの運用（オーナー指示 2026-10-13）**: Opus にレビューさせる
ときは **thinking を `high` 以上にする（`xhigh` でもよい）**。レビューは見落としが
高くつくので、既定の thinking で走らせない。`variant` に `high` / `xhigh` を明示する。

```sh
~/.agents/skills/opencode-model-switch/scripts/opencode-switch-model.sh \
  --model <opus-provider>/<opus-model> --variant high <reviewer-session-id>
```

**注意**: この環境の構成済みプロバイダ（OpenCode Go / CodeBuddy / Command Code）に
**Opus は無い**。現状の Claude 系は `opencode-go/claude-haiku-5-5` のみ。Opus を
使うには先にプロバイダを追加する（`opencode auth login`）。`xhigh` が使えるのは
`variants` に `xhigh` を含むモデルだけ。

## 5. 切り替え後に worker を再開させる

モデルを変えても、止まっていたターンは自動では再開しない。**タスクが
`review` などで自分の手を離れていると claim できず、プロンプトが空振りする**
ことがある。claim できる状態（`queued` で自分の role が一致）かを確認してから
プロンプトする。

```sh
relay next --worker <id>          # 何が runnable か見る
herdr agent prompt <agent> 'モデルを opencode-go/deepseek-v4.1-flash に切り替えた。relay next --worker <id> で claim して続きをやれ'
```

タスクの role に worker が居ないと `unclaimable_role` になる。role を変える
CLI は無いので SQLite で直す（`relay task add` 時にしか role は付けられない）。

```sh
sqlite3 .relay/state.db "update tasks set role='fix-743', updated_at=strftime('%s','now')*1000 where id='T241';"
```

## 6. 新規 worker を起動するとき

`relay worker spawn` は pane 指定が要る。既存 pane を使うなら
`herdr agent start <name> --kind opencode --pane <pane>` で TUI を起動し、
relay へ `relay worker register <id> --role <r> --runtime <pane> --cwd <wt>` で
結び直す。新しく起動した worker は config の新しい既定モデルを読む。

## チェックリスト

- [ ] pane 出力で `Build · <provider>` を確認した（古い provider を握っていないか）
- [ ] 代替モデルが `PONG` を返すことを実測した
- [ ] `providerID` と接頭辞なし `id` の組で `POST /api/session/<SID>/model` を叩いた
- [ ] `GET /api/session/<SID>` で `providerID / id` を確認した
- [ ] 必要なら thinking の `variant` を指定した
- [ ] claim 可能な状態を確認してから worker をプロンプトした
- [ ] 既定も変えるなら `opencode.jsonc` をバックアップしてから編集した

## アンチパターン

- config の `"model"` を変えただけで走っている worker も変わると思う
- `id` にプロバイダ接頭辞を入れる（二重連結になる）
- モデルを変えれば止まったターンが自動再開すると思う（claim → prompt が要る）
- `opencode models` に出ないモデルを指定する（プロバイダ未設定）
- `variants` に無い `variant` を指定する（例: `xhigh` が無いモデル）
- `timeout` コマンドを macOS で使う（無い。素で実行するか `gtimeout`）

## 参考

- 一括スクリプト: [scripts/opencode-switch-model.sh](scripts/opencode-switch-model.sh)
- モデル切り替え: `POST /api/session/{sessionID}/model`（`session.switchModel`）
- モデル一覧: `GET /api/model`
- セッション一覧: `GET /api/session`
- サーバ情報: `opencode api GET /api/status`（`urls` と `pid`）
- OpenAPI: `opencode api GET /openapi.json`
- 既定モデル: `~/.config/opencode/opencode.jsonc` の `"model"` / `providers`
- 使い方の実例: 下の「実例」節

## 実例（2026-10-13）

Command Code のクレジットが切れ、7 体の worker が
`Build · DeepSeek V4.1 Flash Command Code` のまま停止した。手順:

1. `opencode-go/deepseek-v4.1-flash` と `codebuddy/deepseek-v4.1-flash` が
   `PONG`、`commandcode/...` は `insufficient credits`、`ollama/...` は
   `Unauthorized`（`OLLAMA_API_KEY` 未設定）と実測した。
2. `~/.config/opencode/opencode.jsonc` の `"model"` を
   `opencode-go/deepseek-v4.1-flash` に変更（バックアップ取得済み）。
3. `sqlite3 .relay/state.db` から worker の session_id を取り、
   `POST /api/session/<SID>/model` で 6 セッションを一括切り替え。
   一部で `id` に接頭辞を入れてしまい `opencode-go/opencode-go/...` に
   なったので、接頭辞なし `id` で叩き直して修正した。
4. `GET /api/session/<SID>` で全セッションが
   `opencode-go / deepseek-v4.1-flash` を握っていることを確認。
5. `relay next` / `herdr agent prompt` で worker を再開させ、
   PR #617 の rebase と T241 の作業が再開したことを relay の note で確認。
