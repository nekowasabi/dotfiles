# Tab 補完

## Sub-features
初回補完と同一シェルでの再補完。

## How to get to it (user POV)
通常起動で `cd ~/verify-tar` と入力して Tab を押す。

## Driving it with Expect
verify.sh は一時ホームに verify-target を用意する。末尾が get/ に伸びたことを確認し、Ctrl+A、Ctrl+K で消去、計算結果 RESET-5 を確認して再入力する。両方が成功し tab_ms と repeat_tab_ms が残ること。

## Gotchas
Ctrl+U は Zeno に割り当てられている。単一候補の確認であり複数候補の選択は対象外。
