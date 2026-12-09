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
`mise bootstrap` を実行すると、各スキルが `~/.agents/skills` と `~/.claude/skills` にシンボリックリンクされる。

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

#### クラウド環境でevalを実行する
Claude Codeのクラウド環境の中では、Claude Codeにサインインしていないので、そのままでは `claude plugin eval` がモデルを呼び出せない。
長期トークンを環境変数 `CLAUDE_CODE_OAUTH_TOKEN` に設定すると、`mise run eval` が動く。
このトークンはClaudeのサブスクリプションで認証するので、APIの従量課金ではなくプランの利用上限が消費される。

1. 手元のサインインできるマシンで次のコマンドを実行し、ブラウザで承認する。1年間有効なトークンがターミナルに表示される（どこにも保存されない）

    ```bash
    $ claude setup-token
    ```

2. クラウド環境の設定で、次の3つを設定する
    - 環境変数 `CLAUDE_CODE_OAUTH_TOKEN`: 手順1で表示されたトークン
    - 環境変数 `MISE_DISABLE_TOOLS=shellcheck`: クラウド環境からはshellcheckをダウンロードできず、`mise run` のたびにインストールに失敗するため
    - セットアップスクリプト: miseをnpmでインストールし、このリポジトリの `mise.toml` を信頼する（mise.jdx.devとGitHub Releasesはクラウド環境のプロキシで拒否されるため、npmの `@jdxcode/mise` を使う）

        ```bash
        if ! command -v mise >/dev/null; then
          npm install -g @jdxcode/mise --before="$(date -u -d '7 days ago' +%F)"
        fi
        if [ -d dotfiles ]; then
          for d in dotfiles dotfiles/agent-skills/*/; do
            if [ -f "$d/mise.toml" ]; then mise trust -q "$d"; fi
          done
        fi
        ```

3. 新しいセッションを始めると、スキルのディレクトリで `mise run eval` が動く

注意点は次のとおり。

- 環境変数に設定したトークンは、そのクラウド環境で動くClaudeやコマンドからも読める。トークンが漏れると1年間サブスクリプションを使われるので、このリポジトリ専用のクラウド環境に設定する
- `npm install` の `--before` で、公開から7日以上経ったmiseだけを入れる（my-mise.toml の `minimum_release_age` に合わせる）

### セキュリティスキャン
[skills.sh](https://skills.sh/audits) と同じ観点で、プロンプトインジェクション・データ持ち出し・危険なコードなどがないかを次のタスクで確認する。

- `mise run skills:scan`: [Cisco Skill Scanner](https://github.com/cisco-ai-defense/skill-scanner) の静的解析と振る舞い解析を実行する。APIキーは不要で、MEDIUM以上の検出があると失敗する
- `mise run skills:scan:snyk`: skills.sh の監査元の1つである [Snyk Agent Scan](https://github.com/snyk/agent-scan) を実行する。環境変数 `SNYK_TOKEN` に [Snykのアカウント](https://app.snyk.io/account) のAPIトークンを設定する必要がある

skills.sh の残りの監査元であるGen Agent Trust HubとSocketには、スキルを手元でスキャンする公開ツールがない。

## シェルスクリプトの静的解析
シェルスクリプト（拡張子が `.sh` のファイルと `.bashrc`）は [ShellCheck](https://www.shellcheck.net/) で静的解析する。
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
