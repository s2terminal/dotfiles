#!/bin/bash
# 開発用コンテナの起動時に実行する
# ~/.claude に名前付きボリュームをマウントするとイメージの内容が隠れるので、dotfilesを適用し直してから本来のコマンドを実行する
set -euo pipefail

mise --cd ~/dotfiles dotfiles apply --prune

exec "$@"
