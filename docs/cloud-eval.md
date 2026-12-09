# クラウド環境でスキルのevalを実行する
Claude Codeのクラウド環境の中では、Claude Codeにサインインしていないので、そのままでは `claude plugin eval` がモデルを呼び出せない。
長期トークンを環境変数 `CCTOKEN` に設定すると、`mise run eval` が動く。evalのタスクが `CCTOKEN` の値を `CLAUDE_CODE_OAUTH_TOKEN` に入れ直して `claude plugin eval` に渡す。
このトークンはClaudeのサブスクリプションで認証するので、APIの従量課金ではなくプランの利用上限が消費される。

## 手順
1. 手元のサインインできるマシンで次のコマンドを実行し、ブラウザで承認する。1年間有効なトークンがターミナルに表示される（どこにも保存されない）

    ```bash
    $ claude setup-token
    ```

2. クラウド環境の設定で、次の3つを設定する
    - 環境変数 `CCTOKEN`: 手順1で表示されたトークン。`CLAUDE_CODE_OAUTH_TOKEN` という名前で設定しても、クラウド環境はこの変数をセッションに渡さない（2026年12月に確認）ので、別の名前にする
    - 環境変数 `MISE_DISABLE_TOOLS=shellcheck`: miseがshellcheckのリリース情報を `mise-versions.jdx.dev` と `api.github.com` から取得できず、`mise run` のたびにインストールに失敗するため（evalにshellcheckは使わない）
    - セットアップスクリプト: miseをnpmでインストールし、このリポジトリの `mise.toml` を信頼する（mise.jdx.devはクラウド環境のプロキシで拒否されるため、npmの `@jdxcode/mise` を使う）

        ```bash
        if ! command -v mise >/dev/null; then
          npm install -g @jdxcode/mise --before="$(date -u -d '7 days ago' +%F)"
        fi
        if [ -d dotfiles ]; then
          for d in dotfiles dotfiles/agent-skills/*/; do
            if [ -f "$d/mise.toml" ]; then mise trust -q "$d"; fi
          done
        fi
        ```

3. 新しいセッションを始めると、スキルのディレクトリで `mise run eval` が動く

## 注意点
- 環境変数 `CCTOKEN` が設定されていないとき（手元のマシンなど）は、evalのタスクは `CLAUDE_CODE_OAUTH_TOKEN` に触らず、サインイン済みの認証をそのまま使う
- 環境変数に設定したトークンは、そのクラウド環境で動くClaudeやコマンドからも読める。トークンが漏れると1年間サブスクリプションを使われるので、このリポジトリ専用のクラウド環境に設定する
- `npm install` の `--before` で、公開から7日以上経ったmiseだけを入れる（my-mise.toml の `minimum_release_age` に合わせる）
