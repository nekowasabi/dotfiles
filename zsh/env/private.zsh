# Private (takets) environment specific settings
# Guard: mkBefore で先行 source されるため二重読み込みを防止
[[ -n $_PRIVATE_ZSH_LOADED ]] && return
_PRIVATE_ZSH_LOADED=1

export PC="private"

# 復号キーの読み込み（dotenvx用）
[ -f "$HOME/.zshenv.local" ] && source "$HOME/.zshenv.local"

# dotenvx による機密情報の復号と読み込み
# シンボリックリンクを解決して実体パスを使用
_env_zsh_file="$(readlink -f "$HOME/.env.zsh" 2>/dev/null || echo "$HOME/.env.zsh")"
zmodload -F zsh/stat b:zstat
_env_zsh_load() {
  command -v dotenvx &> /dev/null && [ -f "$_env_zsh_file" ] || return 0
  # shellフォーマットで取得してexport（子プロセスに継承されるようにする）
  local vars="$(dotenvx get --format shell -f "$_env_zsh_file" 2>/dev/null)"
  # Why: 空のまま export を eval すると全変数を表示してしまう
  [ -n "$vars" ] && eval "export $vars"
  _env_zsh_mtime="$(zstat +mtime "$_env_zsh_file" 2>/dev/null)"
}
# Why: 起動後に git pull で .env.zsh が更新されても、開いているシェル（tmux の全ペイン）が次のプロンプトで読み直す
# shortcut: .env.zsh から消した変数は unset しない。消したときは reload-shells で作り直す
_env_zsh_precmd() {
  local -a mtime
  zstat -A mtime +mtime "$_env_zsh_file" 2>/dev/null || return 0
  [[ $mtime[1] == "$_env_zsh_mtime" ]] || _env_zsh_load
}
_env_zsh_load
autoload -Uz add-zsh-hook
add-zsh-hook precmd _env_zsh_precmd

# takets専用のPATH設定
export PATH=$PATH:/usr/local/bin:/bin:/usr/bin:$GOROOT/bin:$GOPATH/bin:/Users/takets/.nodebrew/current/bin:/Users/takets/go/bin:/Users/takets/.cargo/bin::$DENO_INSTALL/bin:$PATH:/Users/takets/.deno/bin:/Users/takets/.local/bin:/Users/takets/bin:/Users/takets/tmp/nvim-macos-x86_64/bin:/Users/takets/tmp/nvim-macos-x86_64

# Python environment
export PYENV_ROOT=$HOME/.pyenv

# Deno environment
export DENO_INSTALL="/Users/takets/.deno/bin"

# Neovim debug logging (takets specific)
export NVIM_NODE_LOG_FILE='/Users/takets/nvim_node_log.log'
export NVIM_NODE_LOG_LEVEL=info

# Denops settings (takets specific)
export DENOPS_PATH=/Users/takets/.vim/plugged/denops.vim
export DENOPS_TEST_NVIM=/usr/local/bin/nvim
export DENOPS_TEST_DENOPS_PATH=/Users/takets/.config/nvim/plugged/denops.vim
export DENOPS_TEST_VERBOSE=1

# Mocword configuration (takets specific)
export MOCWORD_DATA='/Users/takets/.config/mocword/mocword.sqlite'

# Google Cloud SDK (takets specific)
if [ -f '/Users/takets/google-cloud-sdk/path.zsh.inc' ]; then
  . '/Users/takets/google-cloud-sdk/path.zsh.inc'
fi

if [ -f '/Users/takets/google-cloud-sdk/completion.zsh.inc' ]; then
  . '/Users/takets/google-cloud-sdk/completion.zsh.inc'
fi

# takets専用のエイリアス
# mise managed - aliases removed to use mise shims
# python, pip, pip3, deno are managed by mise (~/.local/share/mise/shims/)
# mise initialization は common/mise.zsh に移動済み（zeno.zsh より前に読み込む必要があるため）

# Grok Build (self-update / alpha). Login shells: platform/mac-zprofile.zsh via ~/.zprofile.
source "${DOTFILES_ZSH:-$HOME/repos/dotfiles/zsh}/platform/mac-zprofile.zsh"
