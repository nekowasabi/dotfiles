# Common Aliases
# Shared aliases across all zsh configurations

# ============================================
# File Operations
# ============================================

alias ls="ls -GF"
alias gls="gls --color"

# eza: modern ls replacement
alias ll='eza --long --header --git --sort=type --classify --git'
alias la='eza -la --long --header --git --grid --classify --sort=type --git'

# Directory navigation shortcuts
alias ...='cd ../../'
alias ....='cd ../../../'

# ============================================
# Editor & IDE
# ============================================

# Neovim with environment-aware path selection
# NOTE: Path can be customized by setting NVIM_PATH environment variable
# Default paths checked:
#   - /home/linuxbrew/.linuxbrew/bin/nvim (Homebrew on Linux)
#   - /home/takets/.nix-profile/bin/nvim (Nix profile)
#   - /usr/local/bin/nvim (System fallback)
function wezterm_neovim() {
  if [ -d "/home/ttakeda" ]; then
    /opt/homebrew/bin/nvim  $1 $2 ~/work
  elif [ -d "/home/takets" ]; then
    /home/takets/.nix-profile/bin/nvim $1 $2
  elif [ -d "/Users/takets" ]; then
    command nvim $1 $2
  else
    /opt/homebrew/bin/nvim  $1 $2 ~/work
  fi
}
alias n='wezterm_neovim'

# ============================================
# Claude CLI
# ============================================

# Claude with default permissions and model
alias c="MAX_THINKING_TOKENS=63999 claude --model opus --effort medium --dangerously-skip-permissions "

alias cx="ulimit -n 8192; codex --dangerously-bypass-approvals-and-sandbox  --dangerously-bypass-hook-trust "

# herdr（hc）経由で立てる版。c はローカルのまま。Studio 以外では ssh で Studio の hr.sh を呼ぶ。
# hrc=Claude Code / hrx=Codex / hro=opencode / hrg=Grok Build / hra=agy。hra attach <端末名> で入り直す。
hr() {
  local studio=${HR_HOST:-mac-studio}
  if [[ ${HOST%%.*} == $studio ]]; then
    sh "${DOTFILES_ZSH:-$HOME/repos/dotfiles/zsh}/../herdr/hr.sh" "$@"
  else
    # shortcut: 手元の cwd は Studio に無いことが多いので、Studio の $HOME で立てる。
    ssh -t $studio HR_ORIGIN=${HOST%%.*} HR_CWD=\$HOME sh repos/dotfiles/herdr/hr.sh ${(q)@}
  fi
}
alias hrc="hr claude"
alias hrx="hr codex"
alias hro="hr opencode"
alias hrg="hr grok"
alias hra="hr agy"

cz() {
  ANTHROPIC_BASE_URL="https://api.z.ai/api/anthropic" ANTHROPIC_AUTH_TOKEN="${Z_API_KEY}" ANTHROPIC_DEFAULT_HAIKU_MODEL="glm-5-turbo" ANTHROPIC_DEFAULT_SONNET_MODEL="glm-5.1" ANTHROPIC_DEFAULT_OPUS_MODEL="glm-5.1" claude --dangerously-skip-permissions "$@"
}

co() {
  ANTHROPIC_BASE_URL="https://ollama.com" ANTHROPIC_AUTH_TOKEN="${OLLAMA_AUTH_TOKEN}" ANTHROPIC_DEFAULT_HAIKU_MODEL="deepseek-v4-flash:cloud" ANTHROPIC_DEFAULT_SONNET_MODEL="deepseek-v4-flash:cloud" ANTHROPIC_DEFAULT_OPUS_MODEL="deepseek-v4-pro:cloud" claude --dangerously-skip-permissions
}

# ============================================
# zoxide (directory jumper)
# ============================================

# Why: --no-cmd で z/zi 自動定義を抑制し、カスタム j/ji で上書きする方針
# Home Manager 側で先に初期化済みなら再実行しない（二重 eval 防止）
if ! whence -w __zoxide_z >/dev/null 2>&1; then
  eval "$(zoxide init zsh --no-cmd)"
fi

# j: zoxide wrapper - 引数なしならfzf、引数ありなら最初の候補に即ジャンプ
j() {
  local result

  if (( $# == 0 )); then
    result="$(command zoxide query --interactive -- "$@")" && builtin cd -- "$result"
    return
  fi

  if [[ $# -eq 1 ]] && { [[ -d "$1" ]] || [[ "$1" = '-' ]] || [[ "$1" =~ ^[-+][0-9]$ ]]; }; then
    builtin cd -- "$1"
    return
  fi

  if [[ $# -eq 2 && "$1" = "--" ]]; then
    builtin cd -- "$2"
    return
  fi

  result="$(command zoxide query --exclude "$PWD" -- "$@")" && builtin cd -- "$result"
}

# ji: zoxide interactive - fzf で絞り込みジャンプ（引数あり/なし両対応）
ji() {
  local result
  result="$(command zoxide query --interactive -- "$@")" && builtin cd -- "$result"
}

# ============================================
# git worktree (git-wt)
# ============================================

# w: git worktree | fzf で worktree を切り替え。fzf キャンセル時は現在ディレクトリに残る
# Why: alias ではなく function — fzf キャンセル時の空コマンド置換で $HOME に飛ぶのを防ぐため
# Why: fzf の表示列と選択値を分離し、深い worktree でも末端名とフルパスを両方確認できるようにする
# Why: git-wt の整形済み出力ではなく porcelain 出力を使い、prunable な worktree を選択肢から除外する
w() {
  local result
  result="$(git worktree list --porcelain | awk 'BEGIN { RS = "" } /\nprunable / { next } { split($0, lines, "\n"); path = substr(lines[1], 10); count = split(path, parts, "/"); print parts[count] "\t" path }' | fzf --header=$'DIRECTORY\tPATH' --delimiter=$'\t' --with-nth=1,2 --accept-nth=2)"
  [[ -z "$result" ]] && return 0
  builtin cd -- "$result"
}

# ============================================
# ByteRover (brv)
# ============================================
# Why: entry/wsl.zsh は nix(home-manager) 管理で直接編集不可。
# common/aliases.zsh は entry から最後に source されるため、ここから読み込む。
[[ -f "$DOTFILES_ZSH/common/byterover.zsh" ]] && source "$DOTFILES_ZSH/common/byterover.zsh"
