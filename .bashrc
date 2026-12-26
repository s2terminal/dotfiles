# shellcheck shell=bash
# 拡張子とshebangがないので、shellcheckにbashとして解析させる
export PS1='\[\e[1;94m\]\w \[\e[0m\]\$ '
export LANG=ja_JP.UTF-8
export EDITOR=vim
# podman composeが呼び出すDocker Composeを、dockerデーモンではなくPodmanのソケットに接続する
# $UIDはbashの組み込み変数で、id -uと同じ値になる
export DOCKER_HOST=unix:///run/user/$UID/podman/podman.sock
# ディレクトリ移動ごとにタブタイトルを「現在のディレクトリ名」に変更
case "$TERM" in
xterm*|rxvt*)
    PROMPT_COMMAND='echo -ne "\033]0;$(basename "$PWD")\a"'
    ;;
*)
    ;;
esac

alias s='sudo'
alias cp='cp --interactive'
alias mv='mv --interactive'
alias rm='rm --interactive'
alias myfile='s chown --recursive --preserve-root $(id --name --user):$(id --name --group)'
alias dun='podman run --interactive --tty --rm --volume $(pwd):/app --workdir /app'
# podmanは .CreatedAt の見出しを用意していないので、値がない見出し行では CREATED AT を表示する
alias dimages="podman images --format 'table {{truncate .Repository 50}}\t{{.Tag}}\t{{.Size}}\t{{.ID}}\t{{or .CreatedAt \"CREATED AT\"}}'"
alias jstnow='date "+%Y%m%d-%H%M%S"'
alias aptoutdate='sudo apt update && sudo apt upgrade'

# OSC 8ハイパーリンクでクリッカブルなURLを表示する
# 使い方: hlink URL [表示テキスト]
hlink() {
  local url="$1"
  local text="${2:-$1}"
  printf '\e]8;;%s\e\\%s\e]8;;\e\\\n' "$url" "$text"
}
