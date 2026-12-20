#!/bin/sh
set -eu
root=$(cd "$(dirname "$0")/../../.." && pwd -P)
cd "$HOME"
bad=0
for tool in zsh expect fzf git-wt mise zoxide; do
  command -v "$tool" || { echo "不足: $tool" >&2; bad=1; }
done
data=${XDG_DATA_HOME:-$HOME/.local/share}/zinit
for file in .zshrc .zprofile .zshenv .zcompdump "$data/zinit.git/zinit.zsh" "$data/plugins/sindresorhus---pure/pure.zsh"; do
  test -r "$file" || { echo "読み込み不可: $file" >&2; bad=1; }
done
test "$root/zsh" -ef "$HOME/repos/dotfiles/zsh" && grep -Fq 'common/standard.zsh' .zshrc || {
  echo '対象の ~/repos/dotfiles/zsh と ~/.zshrc を確認してください' >&2; bad=1
}
for plugin in yuki-yano---zeno.zsh zsh-users---zsh-autosuggestions zsh-users---zsh-completions junegunn---fzf zdharma-continuum---fast-syntax-highlighting; do
  test -d "$data/plugins/$plugin" || { echo "Zinit 未導入: $plugin" >&2; bad=1; }
done
test "$bad" = 0 || exit 1
zsh --version
test "${1:-}" != doctor || exit 0
umask 077
ZDOTDIR=$(mktemp -d "${TMPDIR:-/tmp}/verify-zsh.XXXXXXXX")
ZDOTDIR=$(cd "$ZDOTDIR" && pwd -P)
export ZDOTDIR
trap 'rm -rf -- "$ZDOTDIR"' EXIT
cp .zcompdump "$ZDOTDIR/"
ln -s "$HOME/.zshenv" "$ZDOTDIR/.zshenv"
ln -s "$HOME/.zprofile" "$ZDOTDIR/.zprofile"
cat > "$ZDOTDIR/.zshrc" <<'ZSH'
source "$HOME/.zshrc"
HISTFILE=$ZDOTDIR/history
export _ZO_DATA_DIR=$ZDOTDIR
ZSH
mkdir "$ZDOTDIR/verify-target"
export TERM=xterm-256color
unset TMUX
expect <<'TCL'
log_user 0
set timeout 10
proc see {token} {
    expect {
        -exact "\033\[6n" {send -- "\033\[1;1R"; exp_continue -continue_timer}
        -exact $token {return}
        -re {get(\x1b\[[0-9;]*m)+/} {if {$token eq "get/"} {return}; exp_continue -continue_timer}
        timeout {error "timeout: $token"}
        eof {error "early EOF: $token"}
    }
}
proc drive {flag} {
    global spawn_id env stty_init
    set stty_init "rows 32 columns 120"
    set start [clock milliseconds]
    spawn -noecho zsh $flag
    set failed [catch {
        see "❯"
        set launch [expr {[clock milliseconds]-$start}]
        send -- "print READY-\$((6*7))\r"
        see "READY-42"
        see "❯"
        set start [clock milliseconds]
        send -- "\r"
        see "❯"
        set enter [expr {[clock milliseconds]-$start}]
        puts "$flag READY-42 startup_ms=$launch enter_ms=$enter"
        if {$flag eq "-i"} {
            send -- "export HOME=\$ZDOTDIR\r"
            see "❯"
            set start [clock milliseconds]
            send -- "cd ~/verify-tar\t"
            see "get/"
            set tab [expr {[clock milliseconds]-$start}]
            send -- "\001\013print RESET-\$((2+3))\r"
            see "RESET-5"
            see "❯"
            set start [clock milliseconds]
            send -- "cd ~/verify-tar\t"
            see "get/"
            set warm [expr {[clock milliseconds]-$start}]
            set start [clock milliseconds]
            send -- "\r"
            see "❯"
            set cd [expr {[clock milliseconds]-$start}]
            send -- "print PWD-\${PWD:t}\r"
            see "PWD-verify-target"
            see "❯"
            set f [open "$env(ZDOTDIR)/.powered_cd.log"]
            set log [string trim [read $f]]
            close $f
            if {[file normalize $log] ne "$env(ZDOTDIR)/verify-target"} {error "cd log mismatch"}
            puts "Tab -> verify-target/ tab_ms=$tab repeat_tab_ms=$warm cd_ms=$cd PWD+log=ok"
            send -- "print HISTORY-\$((7*8))\r"
            see "HISTORY-56"
            see "❯"
            set start [clock milliseconds]
            send -- "\022"
            see "History >"
            set history [expr {[clock milliseconds]-$start}]
            see "HISTORY-"
            send -- "\r"
            see "7*8"
            after 150
            send -- "\r"
            see "HISTORY-56"
            see "❯"
            puts "Ctrl-R -> HISTORY-56 history_ms=$history"
        }
        send -- "\004"
        expect {
            eof {}
            timeout {error "exit timeout"}
        }
    } reason]
    catch {close}
    set status [wait]
    if {$failed} {error $reason}
    if {[llength $status] != 4 || [lrange $status 2 3] ne "0 0"} {error "exit: $status"}
}
drive -il
drive -i
TCL
