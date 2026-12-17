#!/bin/sh
# Claude CodeのPermissionRequest hook。確認ダイアログが出る直前に呼ばれる
#   Bashコマンドに変数展開やコマンド置換（$VAR、${VAR}、$(...)、`...`）が含まれていたら、
#   ダイアログを出さずに却下し、リテラルで書き直すようClaudeに伝える
#   permissions.blockReadsOutsideWorkingDirectories が有効だと、実行時に決まるパスは検証できずダイアログが出るため
#   Claude Codeから標準入力でJSONを受け取る。JSONの読み取りにjqを使うので、jqがPATHにあること
#
# シングルクォートの中身は展開されないので、取り除いてから判定する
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

unquoted=$(printf '%s' "$command" | sed "s/'[^']*'//g")

case "$unquoted" in
  *'$'[A-Za-z_\{\(]* | *'`'*) ;;
  *) exit 0 ;;
esac

printf '%s' "$input" |
  jq -c --arg time "$(date '+%Y-%m-%dT%H:%M:%S%z')" \
    '{time: $time, cwd: .cwd, command: .tool_input.command}' >>"$log_file"

cat <<'EOF'
{
  "systemMessage": "deny-runtime-path.sh: 変数展開やコマンド置換を含むBashコマンドを却下し、Claudeに書き直しを依頼しました（記録先: ~/.claude/deny-runtime-path.log）",
  "hookSpecificOutput": {
    "hookEventName": "PermissionRequest",
    "decision": {
      "behavior": "deny",
      "message": "コマンドに変数展開やコマンド置換（$VAR、$(...)、バッククォート）が含まれていて、実行時に決まるパスを権限チェックで検証できないため却下しました。必要な値を先に別のコマンドで確認し、パスなどをリテラルで直接書いたコマンドに書き直して再実行してください。書き直せない場合は、その理由をユーザーに伝えてください。"
    }
  }
}
EOF
