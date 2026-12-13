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

### どこを開けば何を直せるか

| 直したいもの | 開くファイル |
|---|---|
| 数値（歩く速さ、水分の減り、雨の間隔、靴・日傘・水筒、煽りの言葉など） | `data/config.json` |
| 砂漠の地形（高さ、広さ、砂の色・風紋） | `scenes/world/desert.tscn` の Terrain（「Editor Preview」をオンにするとエディタで見える） |
| 空・太陽・霧・時間ごとの色 | `scenes/world/sky.tscn`（グラデーションは左端 0 時 → 右端 24 時） |
| 物の数・置く距離（オアシス・サボテン・水筒・靴・日傘・地下基地） | `scenes/game.tscn` の Spawners の下の各ノード |
| オアシス・サボテン・拾う物・地下基地の入口の見た目 | `scenes/world/oasis.tscn`、`scenes/items/*.tscn`、`scenes/world/base_entrance.tscn` |
| おじさん（カメラ・足音・口笛・砂ぼこり） | `scenes/player/player.tscn` |
| 煽りじじい | `scenes/npc/old_man.tscn` |
| 雨の粒・跳ね・音 | `scenes/world/rain.tscn` |
| 画面の表示・結果画面・タイトル | `scenes/ui/hud.tscn`、`scenes/ui/result.tscn`、`scenes/ui/lobby.tscn` |
| キー | プロジェクト設定 → 入力マップ（W A S D、E 調べる、V 口笛、Q 水筒、R 日傘、Esc マウス） |
| 3D モデル・音 | `assets/items/<名前>.glb`、`assets/audio/`（同じ名前で差し替えればコードの変更なし。出典は `CREDITS.md`） |

### 遊び方・確認の仕方

- 1 人: 起動して「1人で遊ぶ」。2 人: 1 人が「ホストになる」、もう 1 人がホストの IP を入れて「参加する」（ポート 24680。別の PC なら、ホスト側のファイアウォールで許可）
- 採点: `bash test/run_grade.sh`（1 人用の自動採点）、`bash test/multi_check.sh`（同じ PC で 2 つ起動して接続を確かめる）

### ルール

- 同じシーン（`.tscn`）を2人で同時に編集しない。担当を分ける
- `push` が「rejected」と出たら、先に `git pull` してからもう一度 `git push` する
- 慣れてきたら作業ごとにブランチを切る

  ```powershell
  git switch -c feature/作業名
  ```

  終わったらGitHubでPull requestを出し、確認してから `main` に取り込む
