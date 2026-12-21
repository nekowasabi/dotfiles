# Mac Studio (PC=studio) — rsync_deploy_dotfiles.sh が ~/.zshrc へ配置し、rsync_commit_dotfiles.sh が書き戻す。
# entry/private.zsh (nix store へのリンク) では置き換えない。

command -v git-wt >/dev/null 2>&1 && eval "$(git wt --init zsh)"

# >>> studio-managed-zsh >>>
# Studio 用 (bootstrap-studio.sh が管理)。この2行の間だけ自動更新する。
# 手書きの設定はこのブロックの外に書く。上書きも削除もされない。
# 読み順は nix/home-manager (common.nix + darwin.nix) と同じ。
# mise は zeno より前に読む (deno 初期化のため)。
DOTFILES_ZSH="$HOME/repos/dotfiles/zsh"
source_if_exists() {
  if [ -f "$1" ]; then
    source "$1"
  fi
}
source_if_exists "$DOTFILES_ZSH/common/zinit.zsh"
source_if_exists "$DOTFILES_ZSH/common/standard.zsh"
source_if_exists "$DOTFILES_ZSH/common/mise.zsh"
source_if_exists "$DOTFILES_ZSH/common/plugins.zsh"
source_if_exists "$DOTFILES_ZSH/common/fzf.zsh"
source_if_exists "$DOTFILES_ZSH/common/zeno.zsh"
source_if_exists "$DOTFILES_ZSH/common/functions.zsh"
source_if_exists "$DOTFILES_ZSH/common/aliases.zsh"
source_if_exists "$DOTFILES_ZSH/common/bookmark.zsh"
source_if_exists "$DOTFILES_ZSH/common/herdr.zsh"
source_if_exists "$DOTFILES_ZSH/platform/mac.zsh"
source_if_exists "$DOTFILES_ZSH/env/studio.zsh"
# <<< studio-managed-zsh <<<

# Added by Antigravity CLI installer
export PATH="/Users/takets/.local/bin:$PATH"
