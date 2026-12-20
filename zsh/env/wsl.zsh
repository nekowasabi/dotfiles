# WSL environment specific settings
# Guard: private.zsh と同じ形。二重読み込みで precmd フックが重複登録されるのを防ぐ
[[ -n $_WSL_ZSH_LOADED ]] && return
_WSL_ZSH_LOADED=1

export PC="wsl"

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
  # Why: 空まま export を eval すると全変数を表示してしまう
  [ -n "$vars" ] && eval "export $vars"
  _env_zsh_mtime="$(zstat +mtime "$_env_zsh_file" 2>/dev/null)"
}
# Why: 起動後に git pull で .env.zsh が更新されても、開いているシェル（tmux の全ペイン）が次のプロンプトで読み直す
# shortcut: .env.zsh から消した変数は unset しない。消したときは reload-shells で作り直す
_env_zsh_precmd() {
  [[ "$(zstat +mtime "$_env_zsh_file" 2>/dev/null)" == "$_env_zsh_mtime" ]] || _env_zsh_load
}
_env_zsh_load
autoload -Uz add-zsh-hook
add-zsh-hook precmd _env_zsh_precmd

# SSH Agent設定
# SSH_AUTH_SOCKが設定されていない場合、エージェントを起動
if [ -z "$SSH_AUTH_SOCK" ]; then
	# 既存のagentソケットを探す
	export SSH_AUTH_SOCK="$HOME/.ssh/agent.sock"

	# agentが動いていなければ起動
	if ! ss -a | grep -q "$SSH_AUTH_SOCK"; then
		rm -f "$SSH_AUTH_SOCK"
		eval "$(ssh-agent -a $SSH_AUTH_SOCK -s)" > /dev/null
	fi
fi

# SSH鍵の自動登録（鍵が登録されていない場合のみ）
ssh-add -l &>/dev/null || ssh-add ~/.ssh/id_ed25519 2>/dev/null

# linuxbrewのパス設定
eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"

# Deno環境設定
export PATH="/home/linuxbrew/.linuxbrew/bin:$PATH:/home/takets/.local/bin"

# Denops テスト設定
export DENOPS_TEST_DENOPS_PATH=/home/takets/.config/nvim/plugged/denops.vim
export DENOPS_TEST_NVIM=/usr/local/bin/nvim
export DENOPS_TEST_VIM=/usr/local/bin/vim

# mise: wsl.nix で lib.mkBefore により先に初期化済み
# （zeno.zsh より前に deno が PATH に必要なため）

# ByteRover CLI
export PATH="$HOME/.brv-cli/bin:$PATH"

# Grok Build (self-update / alpha)
# Why: Instead of linuxbrew `/home/linuxbrew/.linuxbrew/bin/grok` (stable),
# prepend `~/.grok/bin` so `grok update --alpha` is the binary that runs.
[[ -d "$HOME/.grok/bin" ]] && export PATH="$HOME/.grok/bin:$PATH"

# Windows 側の PATH (/mnt/*) を使うものだけに絞る
# Why: WSL は Windows の PATH (40項目以上) を自動で足す。/mnt/c は 9P 経由で遅く、
# 存在しないコマンドを1回探すだけで約120msかかっていた。fast-syntax-highlighting は
# 1文字打つごとに打ちかけの単語をコマンド検索するため、入力が引っかかる原因になっていた。
# 使う Windows コマンドのフォルダーだけ残すと、検索は約5msで済む。
# 外したフォルダーのコマンドもフルパスなら実行できる（例: /mnt/c/.../foo.exe）。
typeset -U path
() {
  local -a keep=(
    /mnt/c/Windows/system32                         # clip.exe, cmd.exe, wsl.exe
    /mnt/c/Windows                                  # explorer.exe
    /mnt/c/Windows/System32/WindowsPowerShell/v1.0  # powershell.exe
    /mnt/c/tools/vim/vim90/bin                      # win32yank.exe (Neovim のクリップボード)
  )
  path=(${path:#/mnt/*} ${^keep}(N/))
}
