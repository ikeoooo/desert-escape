# 再開時に自動で表示する（任意）

フックは**プロジェクトの設定**（`.claude/settings.json`）を変えるので、自動では入れない。使うプロジェクトで、自分で追加する。

## 追加する設定の例
```json
{
  "hooks": {
    "SessionStart": [
      { "hooks": [ { "type": "command",
        "command": "bash \"$CLAUDE_PROJECT_DIR/.claude/skills/session-checkpoint/scripts/checkpoint.sh\" show \"$CLAUDE_PROJECT_DIR\"" } ] }
    ]
  }
}
```
- SessionStart は、新しい会話、再開、圧縮のあとに走る。出力がそのまま Claude に渡る。
- 記録が無い・書式が不正のときは何も表示しない／警告だけ出す（会話は止めない）。

## Game Studios のプロジェクトで使う場合
Game Studios の `session-start.sh` は同じファイル・同じ印を読む（25行・3000文字で切る）。**このスキルの記録はそのまま互換**で、フックを二重に入れる必要はない。

## 記録を残すタイミング（フックには任せない）
圧縮の直前に自動で書く方式は、Game Studios でも採っていない（圧縮フックの出力は Claude に届かないため）。**区切りごとに自分で上書きする**のが確実。
