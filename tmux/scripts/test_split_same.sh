#!/bin/sh
# split-same.sh の判定を、隔離した tmux サーバとスタブ（sleep への symlink）で確かめる。本物の接続はしない。
set -eu
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
T="tmux -L split-same-test -f /dev/null"
trap '$T kill-server 2>/dev/null; rm -rf "$tmp"' EXIT
ln -s "$(command -v sleep)" "$tmp/ssh"
ln -s "$(command -v sleep)" "$tmp/hc"
sed 's#exec tmux#echo tmux#' "$here/split-same.sh" > "$tmp/s.sh"
$T new-session -d -s t -x 200 -y 50 -c "$tmp"
$T new-window -t t: "$tmp/ssh 600"
$T new-window -t t: "$tmp/hc 601"
sleep 1
run() { sh "$tmp/s.sh" -h "$($T display -p -t "t:$1.0" '#{pane_tty}')" /x; }
check() { if [ "$1" = "$2" ]; then echo "ok: $2"; else echo "NG: got [$1] want [$2]"; exit 1; fi; }
check "$(run 0)" "tmux split-window -h -c /x"
check "$(run 1)" "tmux split-window -h -c /x $tmp/ssh 600"
check "$(run 2)" "tmux split-window -h -c /x $tmp/hc 601"
