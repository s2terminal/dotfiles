---
tags: [trigger, should-trigger]
max_turns: 5
allowed_tools: [Read, Glob, Grep, Skill]
---

昨日の障害の調査結果を上司向けにまとめて。原因はDBのコネクション枯渇で、コネクションプールの上限を20から50に上げて解消した。再発防止として監視アラートを追加予定。
