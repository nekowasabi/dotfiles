# Mac Studio (private/takets) environment specific settings
# Why: Studio は private と同じ秘密情報・PATH を使う別マシン。private を読んだうえで
#      PC だけ studio にして、rsync_deploy/commit_dotfiles.sh が Studio 用の入口を選べるようにする。
source "${DOTFILES_ZSH:-$HOME/repos/dotfiles/zsh}/env/private.zsh"
export PC="studio"
export PATH="$HOME/.blood/bin:$PATH"
