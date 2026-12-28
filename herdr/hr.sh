#!/bin/sh
# hr: herdr（hc）経由でコーディングエージェントを立てて、その場で attach する。
# 使い方: hr.sh <claude|codex|opencode|grok|agy> [エージェントの引数...] / hr.sh attach <端末名>
# 手打ちの端末は --rm で、エージェントが終わったら hc から消える。ctrl+\ で離れても動き続ける。
# ラベル seat=hand・origin=<打った端末> を付け、disp ラベルは付けない（ディスパッチャの sweep は拾わない）。
set -eu
# ssh の非対話シェルでは hc やエージェントが PATH に無い。
# codex は mise の node に入っているので shims も足す。
PATH=$HOME/.local/bin:$HOME/.local/share/mise/shims:$HOME/.grok/bin:/opt/homebrew/bin:$PATH
claims=${HR_CLAIMS:-${XDG_STATE_HOME:-$HOME/.local/state}/hr/claims}

attach() {
  mkdir -p "$claims"
  # 1 つのペインを操作するのは 1 人だけ: hc は 2 人目の入力も通すので、mkdir に勝った人だけが書ける
  # （pi-agent-router verification/tla/PaneWriter.tla の OneWriterPerPane）。
  # shortcut: attach 側が kill -9 されると印が残り、以後は見るだけになる。古い印は rmdir で消す。
  held="$claims/$1"
  if mkdir "$held" 2>/dev/null; then
    trap 'rmdir "$held"' EXIT
    # ctrl+\ の SIGQUIT も sh に届く。シグナルを exit に変えて、EXIT の trap で印を消す。
    trap 'exit 130' INT TERM HUP QUIT
    hc attach "$1" || true
  else
    echo "hr: $1 は別の端末が操作中なので、見るだけで開く（ctrl+\\ で離れる）" >&2
    hc attach --observe "$1"
  fi
}

[ $# -gt 0 ] || { echo "usage: hr.sh <claude|codex|opencode|grok|agy> [args...] | attach <name>" >&2; exit 2; }
agent=$1
shift
case $agent in
  attach) attach "$1"; exit ;;
  claude | codex | opencode | grok | agy) ;;
  *) echo "hr: unknown agent: $agent" >&2; exit 2 ;;
esac
# hc run はコアの PATH でプログラムを探す。ここで見つけた実体のパスを渡す。
bin=$(command -v "$agent") || { echo "hr: $agent が見つからない" >&2; exit 127; }
case $agent in
  claude) set -- env MAX_THINKING_TOKENS=63999 "$bin" --model opus --effort medium --dangerously-skip-permissions "$@" ;;
  codex) set -- "$bin" --dangerously-bypass-approvals-and-sandbox --dangerously-bypass-hook-trust "$@" ;;
  *) set -- "$bin" "$@" ;;
esac
origin=$(printf %s "${HR_ORIGIN:-$(hostname -s)}" | tr 'A-Z.' 'a-z-' | tr -cd 'a-z0-9-' | cut -c1-12)
name="hr-$agent-$origin-$$"
hc run --bg --rm --no-parent --name "$name" --label seat=hand --label origin="$origin" --label agent="$agent" \
  --cwd "${HR_CWD:-$PWD}" -- "$@" >/dev/null
# Herdr App は herdr.space / herdr.tab ラベルの付いた端末だけを出す。見るだけの端末に付けるので、
# タブを閉じてもエージェントは終わらず、書き手も増えない（OneWriterPerPane）。失敗してもタブが出ないだけ。
hc run --bg --rm --no-parent --no-notify --name "v-$name" --label view="$name" \
  --label herdr.space=hr --label herdr.tab="$name" \
  --cwd "${HR_CWD:-$PWD}" -- hc attach --observe "$name" >/dev/null || echo "hr: Herdr のタブを出せなかった" >&2
if [ -t 0 ]; then attach "$name"; else echo "$name"; fi
