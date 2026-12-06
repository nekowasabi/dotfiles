#!/bin/sh
# Why: 分割先で「元ペインと同じ場所」に居たい。SSH 中なら同じ接続先、hc（herdr-core）中なら
#      同じ hc コマンド、それ以外はカレントディレクトリを引き継いで分割する。
#      tmux-ssh-split は SSH しか扱わず hc 判定を別に足す必要があるため、1本の自前スクリプトにまとめた。
# SSH を速くするには ~/.ssh/config に ControlMaster auto / ControlPath ~/.ssh/cm-%C / ControlPersist 10m を足す
# （分割ごとの認証が既存の接続の再利用になる）。
# usage: split-same.sh -h|-v <pane_tty> <pane_current_path>
set -u

dir="${1:?-h or -v required}"
tty="${2:?pane_tty required}"
path="${3:-$HOME}"

# ペインの前面プロセス（STAT に + を持つもの）の最後の行が一番内側。macOS と Linux(WSL) の ps で共通の書式。
fg=$(ps -o stat= -o args= -t "${tty#/dev/}" 2>/dev/null | awk '$1 ~ /\+/ { $1 = ""; sub(/^ /, ""); line = $0 } END { print line }')
cmd=${fg%% *}
case "${cmd##*/}" in
  ssh | hc | herdr-core)
    # shortcut: ps の args は引用を失うので、空白を含む引数は分割されて再実行される。困ったら引数を pane の @option に残す方式へ。
    exec tmux split-window "$dir" -c "$path" "$fg" ;;
  *)
    exec tmux split-window "$dir" -c "$path" ;;
esac
