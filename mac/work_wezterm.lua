local wezterm = require("wezterm")

local solarized = wezterm.get_builtin_color_schemes()["Solarized Dark - Patched"]
solarized.cursor_bg = "red"

local function is_vim(pane)
	local is_vim_env = pane:get_user_vars().IS_NVIM == 'true'
	if is_vim_env == true then return true end
	-- This gsub is equivalent to POSIX basename(3)
	-- Given "/foo/bar" returns "bar"
	-- Given "c:\\foo\\bar" returns "bar"
	local process_name = string.gsub(pane:get_foreground_process_name(), '(.*[/\\])(.*)', '%2')
	return process_name == 'nvim' or process_name == 'vim'
end

local function is_claude(pane)
  local process = pane:get_foreground_process_info()
  if not process or not process.argv then
    return false
  end
  -- 引数に"claude"が含まれているかチェック
  for _, arg in ipairs(process.argv) do
    if arg:find("claude") then
      return true
    end
  end
  return false
end

wezterm.on("bell", function(window, pane)
  if is_claude(pane) then
    window:toast_notification("Claude Code", "Task completed", nil, 4000)
  end
end)

--- cmd+keys that we want to send to neovim.
local super_vim_keys_map = {
  s = utf8.char(0xAA),
  x = utf8.char(0xAB),
  b = utf8.char(0xAC),
  ['.'] = utf8.char(0xAD),
  c = utf8.char(0xAE),
  d = utf8.char(0xAF),
  a = utf8.char(0xB0),
  g = utf8.char(0xB1),
  r = utf8.char(0xB2),
}

local function bind_super_key_to_vim(key)
	return {
		key = key,
		mods = 'CMD',
		action = wezterm.action_callback(function(win, pane)
			local char = super_vim_keys_map[key]
			if char and is_vim(pane) then
				-- pass the keys through to vim/nvim
				win:perform_action({
					SendKey = { key = char, mods = nil },
				}, pane)
			else
				win:perform_action({
					SendKey = {
						key = key,
						mods = 'CMD'
					}
				}, pane)
			end
		end)
	}
end


return {
-- wsl_domains = wsl_domains,
  default_cwd = "/Users/ttakeda",
  font = wezterm.font("RuikaMono07 Nerd Font", { weight = 7, stretch="Normal", style = 'Normal',  italic = false }),
  font_size = 24,
  enable_csi_u_key_encoding = false,
  enable_kitty_keyboard = true,
  color_schemes = {
    -- Override the builtin Gruvbox Light scheme with our modification.
    ["Solarized Dark - Patched"] = solarized,
  },
  window_padding = {
    left = 0,
    right = 0,
    top = 0,
    bottom = 0,
  },
  color_scheme = "Solarized Dark - Patched",
  use_ime = true,
  hide_tab_bar_if_only_one_tab = true,
  enable_tab_bar = true,
	disable_default_key_bindings = true,
  window_decorations = 'RESIZE',
  mouse_bindings = {
    -- Keep tmux from receiving a press without its release.
    {
      event = { Down = { streak = 1, button = 'Left' } },
      mods = 'CMD',
      mouse_reporting = true,
      action = wezterm.action.Nop,
    },
    {
      event = { Up = { streak = 1, button = 'Left' } },
      mods = 'CMD',
      mouse_reporting = true,
      action = wezterm.action.OpenLinkAtMouseCursor,
    },
    {
      event = { Up = { streak = 1, button = 'Left' } },
      mods = 'CMD',
      action = wezterm.action.OpenLinkAtMouseCursor,
    },
  },
  keys = {
    { key = 'v', mods = 'CMD', action=wezterm.action{PasteFrom="Clipboard"}},
    {
      key = 'Enter',
      mods = 'SHIFT',
      action = wezterm.action.SendString('\n')
    },
    bind_super_key_to_vim('s'),
    -- Why: Cmd+F に tmux の M-f(=ESC+f, \x1b f) を送出させ fuzzy-motion を起動する。
    --      SendKey{ mods='ALT' } ではなく SendString を採用。理由: enable_kitty_keyboard=true 下では
    --      SendKey が kitty 拡張エンコーディングで送られ tmux の素の M-f バインドにマッチしない恐れが
    --      あるため、伝統的な ESC+f バイト列を直接送って確実に M-f として解釈させる。
    { key = 'f', mods = 'CMD', action = wezterm.action.SendString('\x1bf') },
  },
}



-- --- in your wezterm keys config, use it like:
-- keys = {
--    bind_super_key_to_vim('s'),
--   --- others....
-- }

