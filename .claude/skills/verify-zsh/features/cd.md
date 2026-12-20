# ディレクトリ移動

## Sub-features
移動後の再表示と powered_cd_add_log の記録。

## How to get to it (user POV)
2回目の Tab 補完後に Enter で移動する。

## Driving it with Expect
verify.sh が Enter から ❯ までの cd_ms を記録する。PWD の末尾が verify-target で、一時ホームの .powered_cd.log がその絶対パスと一致すれば成功。

## Gotchas
空の移動履歴で測る。既存ログや実際のホームへ書き込まない。
