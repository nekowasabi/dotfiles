#!/bin/sh
# hr: herdr（hc）経由でコーディングエージェントを立てて、その場で attach する。
# 使い方: hr.sh <claude|codex|opencode|grok|agy> [エージェントの引数...] / hr.sh attach <端末名>
# 手打ちの端末は --rm で、エージェントが終わったら hc から消える。ctrl+\ で離れても動き続ける。
# ラベル seat=hand・origin=<打った端末> を付け、disp ラベルは付けない（ディスパッチャの sweep は拾わない）。
set -eu
# ssh の非対話シェルでは hc やエージェントが PATH に無い。
# codex は mise の node に入っているので shims も足す。
PATH=$HOME/.local/bin:$HOME/.local/share/mise/shims:$HOME/.grok/bin:/opt/homebrew/bin:$PATH

attach() {
  hc attach "$1" || true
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
# Why: Keep the Herdr tab separate so closing it leaves the agent running.
# While the view lives, a tab given to the agent itself (Herdr's Keep, from any Mac) is taken back:
# terminal.park drops the pane and leaves the agent running.
# shortcut: park needs the Herdr window open on this machine; without it the extra tab stays.
# shellcheck disable=SC2016 # expanded by the view's own sh
# park needs the address from the event: given a name it clears the labels and leaves the pane.
view='hc events --terminal "$1" --json | while read -r event; do
  case $event in *\"herdr.tab\"*\"terminal\":\"*)
    t=${event##*\"terminal\":\"}
    herdr-app do terminal.park --terminal "${t%%\"*}" ;;
  esac
done >/dev/null 2>&1 &
exec hc attach "$1"'
hc run --bg --rm --no-parent --no-notify --name "v-$name" --label view="$name" \
  --label herdr.space=hr --label herdr.tab="$name" \
  --cwd "${HR_CWD:-$PWD}" -- sh -c "$view" hr-view "$name" >/dev/null || echo "hr: Herdr のタブを出せなかった" >&2
if [ -t 0 ]; then attach "$name"; else echo "$name"; fi
