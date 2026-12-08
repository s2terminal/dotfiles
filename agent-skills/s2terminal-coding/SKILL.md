---
name: s2terminal-coding
description: 'あらゆる言語のファイルで、プログラムを作成したりシェル操作を行う時のガイドライン'
---

- 静的型を使える言語であれば使う
- nominal typingを標準の機能で利用できる場合は使い、辞書のキーに文字列型を避ける
- ユニットテストのdescribeを英語で書く場合は、和訳した日本語のコメントを併記する
- cognitive complexityの低い書き方を優先する
- minimum release ageやcooldown periodを設定できる場合は、7日間に設定する
- 依存関係のauditやscanの結果を確認できる場合は確認し、脆弱性対応はminimum release ageよりも優先
  - uvは2026年6月にuv auditを公式でサポートする
- 外部依存のツールをversion pinningできる場合はpinningする
  - GitHub Actionsは2026年10月に公式で対応している
- zshではなく、bashを使う
- dockerではなく、podmanを使う
- 日時を扱う時は、タイムゾーンを併記する
- 出典を明記できる場合は明記する
- grepやfindのパスには変数や$(...)を使わず、パスをそのまま書く
- BashのgrepやfindではなくGrepツールやGlobツールを使う
