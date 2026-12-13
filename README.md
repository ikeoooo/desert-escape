# 砂漠脱出ゲーム

Godotで作る砂漠脱出ゲーム。

- [タスクシート](https://docs.google.com/spreadsheets/d/1brUoV2Oba0oVWX2TsGQdwNYz-aorCztmg6d_i4Ki2uU/edit): 担当と進み具合
- [要件定義書](requirements.md): 作る内容

## 開発メンバー向け手順

### 最初の1回だけ

1. GitHubのアカウントを作り、招待メールを承認する
2. [Git](https://git-scm.com/) と [Godot](https://godotengine.org/) をインストールする
3. 好きな場所でリポジトリを取得する

   ```powershell
   git clone https://github.com/ikeoooo/desert-escape.git
   ```

4. Godotを開き、「インポート」から `desert-escape` フォルダ内の `project.godot` を選ぶ

### 毎回の作業の流れ

1. 作業を始める前に、最新を取り込む

   ```powershell
   git pull
   ```

2. Godotで作業する
3. 区切りのいいところで保存して送る

   ```powershell
   git add .
   git commit -m "何をしたか"
   git push
   ```

### ルール

- 同じシーン（`.tscn`）を2人で同時に編集しない。担当を分ける
- `push` が「rejected」と出たら、先に `git pull` してからもう一度 `git push` する
- 慣れてきたら作業ごとにブランチを切る

  ```powershell
  git switch -c feature/作業名
  ```

  終わったらGitHubでPull requestを出し、確認してから `main` に取り込む
