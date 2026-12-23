#!/bin/sh
# Claude CodeのPermissionRequest hook。確認ダイアログが出る直前に呼ばれる
#   Bashコマンドに次のどれかが含まれていたら、ダイアログを出さずに却下し、書き直すようClaudeに伝える
#     変数展開やコマンド置換（$VAR、${VAR}、$(...)、`...`）
#     glob（* と ?）
#     cd や pushd のあとに、同じコマンドの中で続くコマンド（権限チェックは cd 後の作業ディレクトリを追跡せず、相対パスを検証できない）
#       cd だけのコマンドは対象外。cd 先が作業ディレクトリの外でダイアログが出る場合に、却下と書き直しを繰り返さないため
#   permissions.blockReadsOutsideWorkingDirectories が有効だと、実行時に決まるパスは検証できずダイアログが出るため
#   Claude Codeから標準入力でJSONを受け取る。JSONの読み取りにjqを使うので、jqがPATHにあること
#
# 展開されない部分は、取り除いてから判定する
#   ヒアドキュメントの本文は、コマンドの引数（パス）ではないので取り除く
#   シングルクォートの中身は、変数もglobも展開されない
#   ダブルクォートの中身は、変数は展開されるがglobは展開されないので、globの判定でだけ取り除く
# 判定は近似で、見逃した場合は通常どおりダイアログが出る
#
# 許可や却下を決めるのは、stdoutに出すJSONの hookSpecificOutput.decision.behavior だけで、終了コードは判断として読まれない
#   何も出力せずにexit 0すると、hookは判断しなかった扱いになり、通常どおり確認ダイアログが出る
#   このスクリプトは "allow" を出さないので、止めるべき操作を確認なしで通すことはない
#   jqが無いなどでコマンドを読み取れないときも、判定に一致せずexit 0になり、ダイアログが出る
#   出典: https://code.claude.com/docs/en/hooks （PermissionRequest の節と、終了コードの表）
#
# 却下したときは、動作を検証できるように次の2つを行う
#   ~/.claude/deny-runtime-path.log に、日時（タイムゾーン付き）、作業ディレクトリ、元のコマンドをJSON Linesで1行ずつ追記する
#     追記の前に1MiBを超えていたら、deny-runtime-path.log.1 に移してから新しく書き始める。古い .log.1 は上書きするので、ログは合計で約2MiBに収まる
#   systemMessage で、却下したことをユーザーの画面に表示する（Claudeには渡らない）

log_file="$HOME/.claude/deny-runtime-path.log"
log_max_bytes=1048576

input=$(cat)
command=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')

# ヒアドキュメントの本文を取り除き、シングルクォートの中身を取り除く
no_single=$(printf '%s\n' "$command" | awk '
  delim != "" { if ($0 == delim) delim = ""; next }
  { print }
  match($0, /<<-?[ \t]*["\047]?[A-Za-z_][A-Za-z0-9_]*/) {
    delim = substr($0, RSTART, RLENGTH)
    sub(/^<<-?[ \t]*["\047]?/, "", delim)
  }
' | sed "s/'[^']*'//g")

# globの判定用に、ダブルクォートの中身と、globではない $? を取り除く
no_quote=$(printf '%s' "$no_single" | sed 's/"[^"]*"//g; s/[$]?//g')

has_runtime_path() {
  case "$no_single" in
    *'$'[A-Za-z_\{\(]* | *'`'*) return 0 ;;
  esac
  case "$no_quote" in
    *'*'* | *'?'*) return 0 ;;
  esac
  # cd や pushd の後ろに ; & | が続くか
  printf '%s\n' "$no_quote" | grep -Eq '(^|[;&|(])[[:space:]]*(cd|pushd)([[:space:]][^;&|]*)?[;&|]'
}

has_runtime_path || exit 0

if [ -f "$log_file" ] && [ "$(wc -c <"$log_file")" -gt "$log_max_bytes" ]; then
  mv -f "$log_file" "$log_file.1"
fi

printf '%s' "$input" |
  jq -c --arg time "$(date '+%Y-%m-%dT%H:%M:%S%z')" \
    '{time: $time, cwd: .cwd, command: .tool_input.command}' >>"$log_file"

cat <<'EOF'
{
  "systemMessage": "deny-runtime-path.sh: 実行時に決まるパスを含むBashコマンドを却下し、Claudeに書き直しを依頼しました（記録先: ~/.claude/deny-runtime-path.log）",
  "hookSpecificOutput": {
    "hookEventName": "PermissionRequest",
    "decision": {
      "behavior": "deny",
      "message": "コマンドに変数展開やコマンド置換（$VAR、$(...)、バッククォート）、glob（* や ?）、または cd の後に続くコマンドが含まれていて、実行時に決まるパスを権限チェックで検証できないため却下しました。権限チェックは同じコマンドの中で cd した後の作業ディレクトリを追跡しないので、cd の後の相対パスも検証できません。ファイルの検索や内容の検索はGrepツールやGlobツールを使ってください。Bashで実行する場合は、cd を使わずにすべてのパスを絶対パスで書くか、cd だけを別のコマンドとして先に実行してください。必要な値やファイル名は先に確認し、リテラルで直接書いてください。書き直せない場合は、その理由をユーザーに伝えてください。"
    }
  }
}
EOF
