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
自分用のAgent Skillsは [agent-skills](agent-skills) に置く。

`mise bootstrap` を実行すると、各スキルが `~/.agents/skills` と `~/.claude/skills` にシンボリックリンクされる。
リンクなので、スキルを編集するとすぐ反映される。
削除や名前変更をしたスキルの古いリンクを消すには、`mise bootstrap --prune-dotfiles` を実行する。

他の人が公開しているスキルは、[mise.toml](mise.toml) の `[tasks.bootstrap]` から `skills add` で入れる。

### Claudeのチャットで使う場合
[.claude-plugin/marketplace.json](.claude-plugin/marketplace.json) に載せたスキルは、プラグインマーケットプレイスとして追加できる。

```
/plugin marketplace add s2terminal/dotfiles
/plugin install markdown-writer@s2terminal
```

Claude Codeでは、このマーケットプレイスのプラグインをインストールしない。
`mise bootstrap` で配置済みのため、インストールすると同じスキルが2つ読み込まれる。

mise設定に依存するスキルは、チャットでは動かないのでmarketplace.jsonに載せない。

## miseで管理しないツール
以下のツールはmiseで管理せず、OSのパッケージマネージャー（`apt` など）でインストールする。

- `tree`: miseのレジストリに登録されていないため
- `podman`: `conmon`・`crun`・`netavark`・`pasta`・`newuidmap`（setuid）や `/etc/containers` 以下の設定など、OS側のコンポーネントに依存するため
- `bubblewrap`: ユーザー名前空間やsetuidを扱うOSレベルのツールであり、miseのレジストリにも登録されていないため
- `socat`: miseのレジストリに登録されておらず、バージョンを揃える必要もないため
- `tmux`: ターミナル起動直後に使うため、miseのactivate前にもPATHにある必要がある。また、`mise upgrade` でバージョンが変わると、起動中の古いtmuxサーバーにアタッチできなくなることがあるため

## ライセンス
[MIT](LICENSE)
