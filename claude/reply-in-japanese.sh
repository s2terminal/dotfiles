#!/bin/sh
# Claude CodeのStop hook。Claudeが応答を終える直前に呼ばれる
#   最後の応答が日本語を1文字も含まない長文なら、応答の終了を止めて「日本語でおk」とClaudeに返す
#   Claude Codeから標準入力でJSONを受け取る。JSONの読み取りにjqを使うので、jqがPATHにあること
#
# 判定
#   ひらがな・カタカナ・漢字が1文字も無く、コードブロック（``` で囲んだ部分）を除いた長さが min_length 文字以上なら英語の長文とみなす
#   コードブロックは英語で書かれるのが普通なので、長さに数えない
#   短い英語の応答（「Done.」など）は止めない
#
# 最後の応答の取り出し方
#   入力JSONの last_assistant_message を使う
#   無い場合は transcript_path のJSON Linesから、テキストを含む最後のassistantメッセージを読む
#
# 無限ループの防止
#   入力JSONの stop_hook_active が true のときは、このhookで止めた後の応答なので、何もせずに終了する
#   「日本語でおk」の後も英語で答えた場合は、そのまま終了させる
#
# 止めるかどうかを決めるのは、stdoutに出すJSONの decision と reason だけ
#   decision が "block" のとき、reason がClaudeに渡り、Claudeは応答を続ける
#   何も出力せずにexit 0すると、通常どおり応答が終わる
#   出典: https://code.claude.com/docs/en/hooks （Stop の節）

min_length=200

input=$(cat)

[ "$(printf '%s' "$input" | jq -r '.stop_hook_active // false')" = "true" ] && exit 0

message=$(printf '%s' "$input" | jq -r '.last_assistant_message // empty')
if [ -z "$message" ]; then
  transcript=$(printf '%s' "$input" | jq -r '.transcript_path // empty')
  [ -f "$transcript" ] || exit 0
  message=$(jq -rs '
    [.[] | select(.type == "assistant")
         | [.message.content[]? | select(.type == "text") | .text] | join("\n")
         | select(. != "")]
    | last // empty
  ' "$transcript")
fi

printf '%s' "$message" |
  jq -Rse --argjson min "$min_length" '
    gsub("```[\\s\\S]*?```"; "") as $prose
    | ($prose | test("[\\p{Hiragana}\\p{Katakana}\\p{Han}]") | not)
      and ($prose | gsub("\\s+"; " ") | length) >= $min
  ' >/dev/null || exit 0

cat <<'EOF'
{
  "decision": "block",
  "reason": "日本語でおk",
  "systemMessage": "reply-in-japanese.sh: 日本語を含まない英語の長文だったため、日本語で答え直すようClaudeに伝えました"
}
EOF
