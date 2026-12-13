# s2terminal-whois-explainer
IPアドレスのwhois結果を自然言語で説明し、国や組織を抽出するgrepコマンドを出力するスキル。

## テスト
このディレクトリで次のコマンドを実行する。
実行するコマンドとオプションは [mise.toml](mise.toml) の `eval` タスクに書いてある。

```bash
$ mise run eval
```

- `--model haiku` は、性能の低いモデルでも期待どおりに動くかを確かめるために付ける
- `--trust-plugin` は、初回の信頼確認を省くために付ける
    - クラウド環境のClaude Codeは対話できず、確認に答えられないため
- `--scaffold` は、テストケースの `files/` にある入力ファイルを作業ディレクトリにコピーするために付ける
- テストケースでは、whoisを実行せず、保存済みのwhois出力を入力ファイルとして渡している
    - WSLのDocker Desktop環境では、Bashを許可したテストが実行できないため
    - テスト環境でwhoisの通信（TCP 43番ポート）が通らない場合があるため
