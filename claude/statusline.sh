#!/bin/sh
# Claude Codeのstatus lineに、セッションの情報を表示する
#   Claude Codeから標準入力でJSONを受け取る。利用上限はrate-limits.shに渡して保存する（herdrのタブバーで表示するため）
#   JSONの読み取りにjqを使うので、jqがPATHにあること（rate-limits.sh saveもjqを使う）
#
# 表示例: Opus 5.5 high, ctx 23%, cache 91% (~23:10, miss 22:48 tools_changed), $1.23
#   Opus 5.5  … モデル名
#   high      … effort（モデルがeffortに対応していなければ表示しない）
#   ctx 23%   … コンテキストの使用率（自動compactまでの枠に対する割合）
#   cache 91% … セッション全体のプロンプトキャッシュのヒット率
#   ~23:10    … キャッシュが切れる時刻。切れた後は「cold」と表示する
#   miss 22:48 tools_changed … 直近のキャッシュミスの時刻と原因。ミスがなければ表示しない
#   $1.23     … セッションのコスト（米ドル）。リスト価格での推定値で、請求額とは異なることがある。/clearで0に戻る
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
    # キャッシュのヒット率（0〜1）と切れる時刻（UNIX時間の秒）。キャッシュの集計がまだないときはnull
    (.prompt_cache // {}
      | [
          (.hit_ratio | if . != null then "\(. * 100 | round)%" else empty end),
          # かっこの中に入れる情報。中身がなければかっこごと出さない
          ([
              # warmがfalseならキャッシュは切れている。strflocaltimeでローカル時刻の時:分にする
              (if .warm == false then "cold"
               elif .expires_at != null then "~\(.expires_at | strflocaltime("%H:%M"))"
               else empty end),
              # 直近のキャッシュミスの時刻と原因（例: "miss 22:48 tools_changed"）
              #   last_miss_causeは次のミスまで残り続けるので、古い原因と分かるよう時刻を添える
              #   原因が複数あれば「+」でつなぐ。原因を特定できなかったミスは時刻だけにする
              (if .last_miss_at != null then
                 ["miss", (.last_miss_at | strflocaltime("%H:%M")), (.last_miss_cause.causes // [] | join("+"))]
                 | map(select(. != "")) | join(" ")
               else empty end)
            ]
            | if length > 0 then "(" + join(", ") + ")" else empty end)
        ]
      | if length > 0 then "cache " + join(" ") else empty end),
    # セッションのコスト。jqには桁数を指定する書式がないので、セント単位の整数にしてから「ドル.セント2桁」に組み立てる
    (.cost.total_cost_usd
      | if . != null then
          (. * 100 | round) as $cents
          | "$\($cents / 100 | floor).\($cents % 100 | tostring | if length < 2 then "0" + . else . end)"
        else empty end)
  ]
  | map(select(. != ""))
  | join(", ")
'
