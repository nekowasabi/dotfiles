---
name: verify-zsh
description: macOS の dotfiles で zsh の起動、プロンプト、Tab、cd、Ctrl+R を実際の対話端末で検証する。設定変更前後の応答時間比較と回帰確認に使う。
---

[機能一覧](features/README.md)を読み、リポジトリのルートで実行する。

## Doctor

`./.claude/skills/verify-zsh/verify.sh doctor` は実行ファイル、起動ファイル、補完キャッシュ、プラグイン、配置先を読み取り専用で確認する。失敗時は表示された不足をまとめて解消する。対象は ~/repos/dotfiles の macOS 個人環境。~/repos/private_dotfiles/nix/home-manager/modules/home/common.nix から生成済みの ~/.zshrc を使う。生成元自体は実行に不要。初回インストール直後で .zcompdump がない場合は通常の zsh を一度起動して終了する。

## Launch

下記の一括実行で、ホームから Expect の独立した疑似端末で `zsh -il`、`zsh -i` を順に起動する。Pure の ❯ と計算結果 READY-42 の両方を要求する。起動ファイル、Zinit、外部サービスのキャッシュは実環境と共有するため並列実行しない。起動フックの通信やキャッシュ更新は起こり得る。

## Drive

```sh
(
  set -eu
  run=$(mktemp -d "$HOME/verify-zsh.XXXXXXXX")
  echo "$run"
  for n in 1 2 3; do
    ./.claude/skills/verify-zsh/verify.sh > "$run/$n.log" 2>&1
    cat "$run/$n.log"
  done
  test -s "$run/3.log"
)
```

## Evidence

各ログに操作、観測結果、ミリ秒を残す。終了コード0と全項目の成功を必須とする。10秒の応答待ちは停止検出用。速度は同じ端末条件で変更前後の中央値を比較し、個々の値も報告する。初回と再試行は分ける。実端末の全文や環境変数は保存しない。

## Cleanup

各端末は Ctrl+D で終了し、失敗時も自分の疑似端末を閉じて子を回収する。終了時に一時 ZDOTDIR だけを消す。表示された証拠ディレクトリのログが残っていることを確認する。

## Helpers

`./.claude/skills/verify-zsh/verify.sh` で1組を実行する。空の一時領域に補完キャッシュを複製し、実際の設定を読み込んだ後に履歴を分離する。通常起動の空 Enter 計測後は HOME も切り替える。実履歴の件数や個人設定に依存する補完速度はこの結果から推定しない。
