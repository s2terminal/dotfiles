#!/bin/sh
# Claude Codeのstatus lineに、セッションの情報を表示する
#   Claude Codeから標準入力でJSONを受け取る。利用上限はrate-limits.shに渡して保存する（herdrのタブバーで表示するため）
#   JSONの読み取りにjqを使うので、jqがPATHにあること（rate-limits.sh saveもjqを使う）
#
# 表示例: Opus 5.5 high · ctx 23% · cache 91%
#   Opus 5.5  … モデル名
#   high      … effort（モデルがeffortに対応していなければ表示しない）
#   ctx 23%   … コンテキストの使用率（自動compactまでの枠に対する割合）
#   cache 91% … セッション全体のプロンプトキャッシュのヒット率
#   最初の応答の前など、値がまだないものは表示しない

# -e: コマンドが失敗したらそこで止める。-u: 未定義の変数を使ったらエラーにする
set -eu

# 標準入力は1回しか読めないので、変数に入れてから2か所で使う
input=$(cat)

# 利用上限を保存する。失敗してもstatus lineの表示は続ける
printf '%s' "$input" | "$(dirname "$0")/rate-limits.sh" save || true

printf '%s' "$input" | jq -r '
  [
    # モデル名とeffort（例: "Opus 5.5 high"）
    ([.model.display_name, .effort.level] | map(select(. != null)) | join(" ")),
    # コンテキストの使用率。最初の応答の前はnull
    (.context_window.used_percentage | if . != null then "ctx \(. | round)%" else empty end),
    # キャッシュのヒット率（0〜1）。キャッシュの集計がまだないときはnull
    (.prompt_cache.hit_ratio | if . != null then "cache \(. * 100 | round)%" else empty end)
  ]
  | map(select(. != ""))
  | join(" · ")
'
