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

## ライセンス
[MIT](LICENSE)
