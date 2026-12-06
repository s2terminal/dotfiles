# s2terminal-whois-explainer
IPアドレスのwhois結果を自然言語で説明し、国や組織を抽出するgrepコマンドを出力するスキル。

## テスト
リポジトリのルートで次のコマンドを実行する。

```bash
$ mise run skills:eval --model haiku s2terminal-whois-explainer --scaffold
```

- `--scaffold` は、テストケースの `files/` にある入力ファイルを作業ディレクトリにコピーするために付ける
- テストケースでは、whoisを実行せず、保存済みのwhois出力を入力ファイルとして渡している
    - WSLのDocker Desktop環境では、Bashを許可したテストが実行できないため
    - テスト環境でwhoisの通信（TCP 43番ポート）が通らない場合があるため
