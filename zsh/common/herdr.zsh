# herdr (hc) completion
# Why: `hc attach <Tab>` で `hc ls --all` のプロセス（端末名）を補完する。
# hc の実バイナリは環境により異なるため、出力形式に依存しない汎用パーサーで
# テキスト行の先頭フィールドと JSON の id/name/terminal/session/title を抽出する。
# hc が無い・失敗した場合は黙って何も補完しない（既存の補完を壊さない）。

_hc_ls_names() {
  local out line first rest
  local -a names seen
  out="$(command hc ls --all 2>/dev/null)" || return 1
  [[ -n $out ]] || return 1

  # JSON 出力: python3 があれば再帰的に id/name 系フィールドを集める。
  # python3 が使えない・パース失敗時はテキストパースへフォールスルーする。
  if [[ $out == \{* || $out == \[* ]] && command -v python3 >/dev/null 2>&1; then
    names=("${(@f)$(print -r -- "$out" | python3 -c '
import json, sys
try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(0)
seen = set()
def walk(v):
    if isinstance(v, dict):
        for k in ("id", "name", "terminal", "session", "title", "label"):
            if k in v and isinstance(v[k], str) and v[k] and v[k] not in seen:
                seen.add(v[k]); print(v[k])
        for v2 in v.values():
            walk(v2)
    elif isinstance(v, list):
        for item in v:
            walk(item)
walk(data)
' 2>/dev/null)}")
    if (( ${#names} )); then
      print -l -- "${names[@]}"
      return 0
    fi
    # fall through to text parsing below
  fi

  # テキスト出力: 各行の先頭フィールドを候補にする。
  # ヘッダ行（ID/NAME 等）・区切り行・空行は除外する。
  # JSON 行（python3 が使えない場合）は候補にしない。
  for line in "${(@f)out}"; do
    [[ -n $line ]] || continue
    [[ $line == \{* || $line == \[* ]] && continue
    [[ $line == -* || $line == +* ]] && continue
    # ヘッダ行: 先頭が ID/NAME/TERMINAL 等で、区切り文字を含む行。
    local lower="${line:l}"
    if [[ $lower == *id* && $lower == *name* ]] || [[ $lower == *terminal* && $lower == *status* ]]; then
      continue
    fi
    # "key: value" 形式なら value を候補にする。
    if [[ $line == *:* ]]; then
      first="${line%%:*}"
      rest="${line#*:}"
      rest="${rest##[[:space:]]##}"
      [[ -n $rest ]] && first="$rest"
    else
      first="${line%%[[:space:]]*}"
    fi
    # 識別子らしいトークンのみ（パス・数値のみ・記号混じりは除外）。
    [[ $first == [A-Za-z0-9][A-Za-z0-9._-]* ]] || continue
    [[ $first == *"/"* ]] && continue
    if (( ${seen[(I)$first]} == 0 )); then
      seen+=("$first")
      names+=("$first")
    fi
  done
  (( ${#names} )) && print -l -- "${names[@]}"
  return 0
}

_hc() {
  local sub="${words[2]-}"
  # `hc attach <Tab>`: 3 番目（attach の引数）でプロセス名を補完する。
  if (( CURRENT == 3 )) && [[ $sub == attach ]]; then
    local -a candidates matches
    candidates=("${(@f)$(_hc_ls_names)}") 2>/dev/null
    (( ${#candidates} )) || return 0
    local pre="${PREFIX-}" suf="${SUFFIX-}"
    local needle="${(Q)pre}${(Q)suf}"
    if [[ -z $needle ]]; then
      compadd -- "${candidates[@]}"
      return
    fi
    for c in "${candidates[@]}"; do
      [[ $c == *"$needle"* ]] && matches+=("$c")
    done
    (( ${#matches} )) || return 0
    compadd -U -M 'l:|=* r:|=*' -- "${matches[@]}"
    return
  fi
  # `hc <Tab>`: 既知のサブコマンドだけを補完する（他は既定補完に委ねる）。
  if (( CURRENT == 2 )); then
    compadd -- attach ls
    return
  fi
}

if (( ${+functions[compdef]} )); then
  compdef _hc hc
else
  typeset -ga precmd_functions
  if (( ${precmd_functions[(I)_hc_register]} == 0 )); then
    precmd_functions+=(_hc_register)
  fi
fi

_hc_register() {
  emulate -L zsh
  (( ${+functions[compdef]} )) || return 0
  compdef _hc hc
  local fn
  local -a kept
  for fn in "${precmd_functions[@]}"; do
    [[ $fn == _hc_register ]] && continue
    kept+=("$fn")
  done
  precmd_functions=("${kept[@]}")
  return 0
}
