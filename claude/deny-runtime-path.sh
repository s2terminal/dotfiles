#!/bin/sh
# Claude CodeのPermissionRequest hook。確認ダイアログが出る直前に呼ばれる
#   Bashコマンドに変数展開やコマンド置換（$VAR、${VAR}、$(...)、`...`）、glob（* と ?）が含まれていたら、
#   ダイアログを出さずに却下し、リテラルで書き直すかGrep・Globツールを使うようClaudeに伝える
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
#   systemMessage で、却下したことをユーザーの画面に表示する（Claudeには渡らない）

log_file="$HOME/.claude/deny-runtime-path.log"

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

case "$no_single" in
  *'$'[A-Za-z_\{\(]* | *'`'*) ;;
  *)
    case "$no_quote" in
      *'*'* | *'?'*) ;;
      *) exit 0 ;;
    esac
    ;;
esac

printf '%s' "$input" |
  jq -c --arg time "$(date '+%Y-%m-%dT%H:%M:%S%z')" \
    '{time: $time, cwd: .cwd, command: .tool_input.command}' >>"$log_file"

cat <<'EOF'
{
  "systemMessage": "deny-runtime-path.sh: 変数展開・コマンド置換・globを含むBashコマンドを却下し、Claudeに書き直しを依頼しました（記録先: ~/.claude/deny-runtime-path.log）",
  "hookSpecificOutput": {
    "hookEventName": "PermissionRequest",
    "decision": {
      "behavior": "deny",
      "message": "コマンドに変数展開やコマンド置換（$VAR、$(...)、バッククォート）、またはglob（* や ?）が含まれていて、実行時に決まるパスを権限チェックで検証できないため却下しました。ファイルの検索や内容の検索はGrepツールやGlobツールを使ってください。Bashで実行する場合は、必要な値やファイル名を先に確認し、パスをリテラルで直接書いたコマンドに書き直して再実行してください。書き直せない場合は、その理由をユーザーに伝えてください。"
    }
  }
}
EOF
