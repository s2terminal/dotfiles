#!/bin/sh
# Claudeの利用上限（5時間枠・週枠）を表示する
#   rate-limits.sh save: statusline.sh（Claude Codeのstatus line）から呼ぶ。標準入力のJSONから利用上限を保存する（Claude Codeの画面には何も表示しない）
#   rate-limits.sh:      herdrのタブバーから呼ぶ。保存した値を表示する（jqがPATHになくても動くよう、shとdateだけを使う）
#
# 表示例: Claude 5h: 36%(~03:20) 7d: 11%
#   5h: 36%(~03:20) … 5時間枠を36%使用。03:20にリセットされる
#   7d: 11%         … 週枠（7日間）を11%使用

# -e: コマンドが失敗したらそこで止める。-u: 未定義の変数を使ったらエラーにする
set -eu

# 利用上限を保存するファイル。XDG_CACHE_HOMEが未設定なら ~/.cache を使う
cache="${XDG_CACHE_HOME:-$HOME/.cache}/claude-rate-limits.txt"

# ---- 保存（Claude Codeのstatus lineから `save` 付きで呼ばれたとき） ----
if [ "${1:-}" = save ]; then
  # 標準入力のJSONから4つの値を取り出し、`|` 区切りの1行にする
  #   例: 36|1796581200|11|1796853600
  # 値がない欄は空文字になる（例: 週枠だけなら `||11|1796853600`）
  line=$(jq -r '.rate_limits // empty
    | [.five_hour.used_percentage, .five_hour.resets_at, .seven_day.used_percentage, .seven_day.resets_at]
    | map(. // "" | tostring) | join("|")')
  # rate_limitsはサブスクリプション利用時で、セッション最初の応答の後にだけ届く。届いていなければ前の値を残す
  if [ -n "$line" ]; then
    mkdir -p "$(dirname "$cache")"
    # 一時ファイル（$$はこのプロセスの番号）に書いてから置き換え、書きかけのファイルを読まれないようにする
    printf '%s\n' "$line" > "$cache.$$" && mv "$cache.$$" "$cache"
  fi
  exit 0
fi

# ---- 表示（herdrのタブバーから引数なしで呼ばれたとき） ----
# まだ一度も保存されていなければ、何も表示せずに終わる（herdrはその欄を空にする）
[ -r "$cache" ] || exit 0

# 保存したファイルの1行を `|` で区切り、4つの変数に読み込む
#   five_hour_percent:   5時間枠の使用率（0〜100。小数のこともある）
#   five_hour_resets_at: 5時間枠がリセットされる時刻（UNIX時間の秒）
#   seven_day_percent:   週枠の使用率（0〜100）
#   seven_day_resets_at: 週枠がリセットされる時刻（UNIX時間の秒）
IFS='|' read -r five_hour_percent five_hour_resets_at seven_day_percent seven_day_resets_at < "$cache" || true

# 現在時刻（UNIX時間の秒）
now=$(date +%s)
out=""

# 5時間枠: 使用率があり、リセット時刻がまだ来ていなければ「5h: 36%(~03:20)」の形にする
#   ${変数%.*} は小数点以下を取り除く（数値の比較は整数でしかできないため）
#   比較できない値（空など）のときのエラーは 2>/dev/null で捨て、表示しない扱いにする
if [ -n "$five_hour_percent" ] && [ "${five_hour_resets_at%.*}" -gt "$now" ] 2>/dev/null; then
  # printf '%.0f' で使用率を四捨五入し、date -d @秒 でリセット時刻を時:分にする
  out="5h: $(printf '%.0f' "$five_hour_percent")%(~$(date -d "@${five_hour_resets_at%.*}" +%H:%M))"
fi

# 週枠: 同じ条件で「7d: 11%」の形にする
if [ -n "$seven_day_percent" ] && [ "${seven_day_resets_at%.*}" -gt "$now" ] 2>/dev/null; then
  # ${out:+...} は、outが空でないときだけ「5時間枠の表示 」（末尾に空白）を前に付ける
  out="${out:+$out }7d: $(printf '%.0f' "$seven_day_percent")%"
fi

# 表示するものがあれば先頭に「Claude」を付けて出力する
[ -z "$out" ] || printf 'Claude %s\n' "$out"
