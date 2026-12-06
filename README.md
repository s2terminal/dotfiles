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

`evals/` を持つスキルは、次のタスクでテストできる。
スキルあり・なしの両方で各テストケースを実行して採点し、結果をスキルの `evals/results/` に書き出す。

```bash
$ mise run skills:eval <スキルのディレクトリ名>
```

- 内部ではスキルのディレクトリで `claude plugin eval .` を実行する
- 結果がモデルによって変わるので、モデルを `claude-haiku-5-5` に固定している
    - 性能の低いモデルでも期待どおりに動く、堅牢なスキルであることを確かめるため
    - 別のモデルで試す場合は `--model claude-sonnet-5-5` のように指定する
- スキル名の後ろの引数は `claude plugin eval` にそのまま渡す

### セキュリティスキャン
[skills.sh](https://skills.sh/audits) と同じ観点で、プロンプトインジェクション・データ持ち出し・危険なコードなどがないかを次のタスクで確認する。

- `mise run skills:scan`: [Cisco Skill Scanner](https://github.com/cisco-ai-defense/skill-scanner) の静的解析と振る舞い解析を実行する。APIキーは不要で、MEDIUM以上の検出があると失敗する
- `mise run skills:scan:snyk`: skills.sh の監査元の1つである [Snyk Agent Scan](https://github.com/snyk/agent-scan) を実行する。環境変数 `SNYK_TOKEN` に [Snykのアカウント](https://app.snyk.io/account) のAPIトークンを設定する必要がある

skills.sh の残りの監査元であるGen Agent Trust HubとSocketには、スキルを手元でスキャンする公開ツールがない。

## miseで管理しないツール
以下のツールはmiseで管理せず、OSのパッケージマネージャー（`apt` など）でインストールする。

- `tree`: miseのレジストリに登録されていないため
- `podman`: `conmon`・`crun`・`netavark`・`pasta`・`newuidmap`（setuid）や `/etc/containers` 以下の設定など、OS側のコンポーネントに依存するため
- `bubblewrap`: ユーザー名前空間やsetuidを扱うOSレベルのツールであり、miseのレジストリにも登録されていないため
- `socat`: miseのレジストリに登録されておらず、バージョンを揃える必要もないため
- `tmux`: ターミナル起動直後に使うため、miseのactivate前にもPATHにある必要がある。また、`mise upgrade` でバージョンが変わると、起動中の古いtmuxサーバーにアタッチできなくなることがあるため

## ライセンス
[MIT](LICENSE)
