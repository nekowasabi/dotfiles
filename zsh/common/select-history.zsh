# ============================================================================
# select-history: Ctrl+R でコマンド履歴をfzfで検索（フィルタリング対応）
#
# 除外キーワードを追加するには任意のzshrcに追記:
#   HISTORY_FILTER_KEYWORDS+=('除外したいパターン')
# ============================================================================
typeset -ga HISTORY_FILTER_KEYWORDS
HISTORY_FILTER_KEYWORDS=(
    'CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS'
)

function select-history() {
    local selected
    selected=$(
        if (( ${#HISTORY_FILTER_KEYWORDS[@]} )); then
            history -n -r 1 | grep -vE -- "${(j:|:)HISTORY_FILTER_KEYWORDS}"
        else
            history -n -r 1
        fi | fzf --no-sort +m --query "$LBUFFER" --prompt="History > "
    ) || return
    BUFFER=$selected
    CURSOR=$#BUFFER
}
zle -N select-history
bindkey '^r' select-history
