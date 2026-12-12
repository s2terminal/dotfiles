# shellcheck shell=bash
# 開発用コンテナの ~/.bashrc で、dotfilesの.bashrcの後に読み込む
eval "$(mise activate bash)"

# ホストと見分けがつくように、PS1の先頭に [container] を付ける
# CONTAINER_PROJECT を設定すると [container:名前] になる
PS1="\[\e[1;30;43m\][container${CONTAINER_PROJECT:+:$CONTAINER_PROJECT}]\[\e[0m\] ${PS1}"
