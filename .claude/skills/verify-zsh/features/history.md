# 履歴検索

## Sub-features
Ctrl+R の表示、最新候補の選択と再実行。

## How to get to it (user POV)
計算式を実行し、Ctrl+R を押し、先頭の候補を Enter で選び、もう一度 Enter を押す。

## Driving it with Expect
verify.sh が `print HISTORY-$((7*8))` を実行する。History > までを history_ms に記録し、候補を選んだ後に再び HISTORY-56 と ❯ が返れば成功。

## Gotchas
fzf の表示名と履歴の並び順に依存する。検証用履歴のみで、検索語による絞り込みは測定しない。
