# dotfiles
s2terminalのdotfiles

## 使い方
[mise](https://mise.jdx.dev/)をインストールし、このリポジトリをcloneしてそのディレクトリに移動する。

```bash
$ mise trust
$ mise bootstrap
```

`mise bootstrap` は [mise.toml](mise.toml) の `[dotfiles]` エントリを適用し、ツールをインストールする。
dotfilesだけを適用する場合は `mise dotfiles apply` を実行する。

`git pull` で取り込んだ変更は、`~/.claude/settings.json` 以外はそのまま反映される。
`~/.claude/settings.json` に反映するには、pullした後に `mise dotfiles apply` を再実行する。

## Agent Skills
[mise.toml](mise.toml) の `[skills]` で宣言したスキルは、`mise bootstrap`（または `mise install`）を実行すると `~/.agents/skills` と `~/.claude/skills` にシンボリックリンクされる。
mise 2026.12.4 以降が必要。

- 自分のスキルは `agent-skills/` に置き、`[skills]` に `source = "path:agent-skills/<スキルのディレクトリ名>"` のエントリを足す
- 他の人が公開しているスキルは `mise skills add <スキルのディレクトリのGitHub URL>` で `[skills]` に追記する
- リンクだけを貼り直す場合は `mise skills sync` を実行する

以前の `[dotfiles]` の `symlink-each` で作ったスキルのディレクトリが残っていると、mise はリンクを作らずにスキップする。
移行するときは一度だけ次を実行して、古いディレクトリを消してからリンクを貼り直す。

```bash
$ rm -r ~/.agents/skills/s2terminal-* ~/.claude/skills/s2terminal-*
$ mise skills sync
```

`evals/` を持つスキルは、スキルのディレクトリにある `mise.toml` の `eval` タスクでテストできる。
モデルや `claude plugin eval` のオプションはスキルごとにこのタスクで指定する。
結果はスキルの `evals/results/` に書き出される。

```bash
$ mise -C agent-skills/<スキルのディレクトリ名> run eval
```

- 結果がモデルによって変わるので、各スキルの `eval` タスクではモデルを `--model haiku` で固定する
    - 性能の低いモデルでも期待どおりに動く、堅牢なスキルであることを確かめるため
- `mise run eval` の後ろに書いた引数は `claude plugin eval` に渡される
    - 例: `--model sonnet` で別のモデルを試す、`--case <名前>` でケースを絞る

クラウド環境でevalを実行する手順は [docs/cloud-eval.md](docs/cloud-eval.md) にある。

### セキュリティスキャン
[skills.sh](https://skills.sh/audits) と同じ観点で、プロンプトインジェクション・データ持ち出し・危険なコードなどがないかを次のタスクで確認する。

- `mise run skills:scan`: [Cisco Skill Scanner](https://github.com/cisco-ai-defense/skill-scanner) の静的解析と振る舞い解析を実行する。APIキーは不要で、MEDIUM以上の検出があると失敗する
- `mise run skills:scan:snyk`: skills.sh の監査元の1つである [Snyk Agent Scan](https://github.com/snyk/agent-scan) を実行する。環境変数 `SNYK_TOKEN` に [Snykのアカウント](https://app.snyk.io/account) のAPIトークンを設定する必要がある

skills.sh の残りの監査元であるGen Agent Trust HubとSocketには、スキルを手元でスキャンする公開ツールがない。

## 開発用コンテナ
[container/Containerfile](container/Containerfile) は、このリポジトリのdotfilesを適用してClaude Codeを動かす、自分用の開発コンテナである。

### イメージのビルド
次のmiseタスクで、イメージ `s2terminal-container` をビルドする。
ビルド時点のリポジトリの内容がイメージにコピーされるので、dotfilesを更新したら再ビルドする。

```bash
$ mise run container:build
```

- `mise run container:build` の後ろに書いた引数は `podman build` に渡される
    - 例: `--no-cache` で、ツールを入れ直して最新のバージョンにする

### アプリケーションへのアタッチ
1. [container/compose.override.yaml](container/compose.override.yaml) を、アプリケーションの `compose.yaml` と同じディレクトリにコピーする
2. `compose.override.yaml` の `app` を、アプリケーションのサービス名に置き換える
3. `compose.override.yaml` をコミットしないようignoreする
4. アプリケーションのディレクトリで、次のコマンドでコンテナを起動して入る

```bash
$ podman compose up
$ podman compose exec container bash
```

状態を消すには `podman compose down --volumes` を実行する。

## シェルスクリプトの静的解析
シェルスクリプト（拡張子が `.sh` と `.bashrc` のファイル）は [ShellCheck](https://www.shellcheck.net/) で静的解析する。
ShellCheckは `mise bootstrap` でこのリポジトリにだけインストールされる。

```bash
$ mise run lint
```

同じタスクをGitHub Actionsでもpushとプルリクエストのたびに実行する。
`mise.toml` に埋め込んだスクリプト（`run` や `postinstall`）は対象外。

## miseで管理しないツール
以下のツールはmiseで管理せず、OSのパッケージマネージャー（`apt` など）でインストールする。

- `tree`, `bubblewrap`, `socat`: miseのレジストリに登録されておらず、バージョンを揃える必要もないため
- `podman`: `conmon`・`crun`・`netavark`・`pasta`・`newuidmap`（setuid）や `/etc/containers` 以下の設定など、OS側のコンポーネントに依存するため
- `tmux`: ターミナル起動直後に使うため、miseのactivate前にもPATHにある必要がある。また、`mise upgrade` でバージョンが変わると、起動中の古いtmuxサーバーにアタッチできなくなることがあるため

## ライセンス
[MIT](LICENSE).
