# 起動とプロンプト

## Sub-features
通常起動、ログイン起動、空行の再表示。

## How to get to it (user POV)
ホームで zsh を起動し、最初のコマンドを入力した後、空のまま Enter を押す。

## Driving it with Expect
verify.sh の drive -il と drive -i が ❯ までの startup_ms を記録する。計算式を入力して READY-42 が返り、空 Enter 後も ❯ が戻れば成功。再表示は enter_ms に記録する。

## Gotchas
Pure の記号変更で失敗する。起動時間には最初のコマンドの実行時間を含めない。
