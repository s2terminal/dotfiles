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

command=$(jq -r '.tool_input.command // empty')

unquoted=$(printf '%s' "$command" | sed "s/'[^']*'//g")

case "$unquoted" in
  *'$'[A-Za-z_\{\(]* | *'`'*) ;;
  *) exit 0 ;;
esac

cat <<'EOF'
{
  "hookSpecificOutput": {
    "hookEventName": "PermissionRequest",
    "decision": {
      "behavior": "deny",
      "message": "コマンドに変数展開やコマンド置換（$VAR、$(...)、バッククォート）が含まれていて、実行時に決まるパスを権限チェックで検証できないため却下しました。必要な値を先に別のコマンドで確認し、パスなどをリテラルで直接書いたコマンドに書き直して再実行してください。書き直せない場合は、その理由をユーザーに伝えてください。"
    }
  }
}
EOF
