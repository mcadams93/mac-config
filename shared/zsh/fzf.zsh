#! /usr/bin/zsh

export FZF_DEFAULT_OPTS=''

if [ "${LIGHT_COLORSCHEME:-0}" -eq 1 ]; then
  export FZF_DEFAULT_OPTS=$FZF_DEFAULT_OPTS'
    --color=light'
fi

case "$COLORSCHEME" in
dawnfox)
  export FZF_DEFAULT_OPTS=$FZF_DEFAULT_OPTS'
    --color=bg+:#ebdfe4'
  ;;
rose-pine | rose-pine-main)
  export FZF_DEFAULT_OPTS=$FZF_DEFAULT_OPTS"
    --color=fg:#908caa,bg:#191724,hl:#ebbcba
    --color=fg+:#e0def4,bg+:#26233a,hl+:#ebbcba
    --color=border:#403d52,header:#31748f,gutter:#191724
    --color=spinner:#f6c177,info:#9ccfd8
    --color=pointer:#c4a7e7,marker:#eb6f92,prompt:#908caa"
  ;;
rose-pine-moon)
  export FZF_DEFAULT_OPTS=$FZF_DEFAULT_OPTS"
    --color=fg:#908caa,bg:#232136,hl:#ea9a97
    --color=fg+:#e0def4,bg+:#393552,hl+:#ea9a97
    --color=border:#44415a,header:#3e8fb0,gutter:#232136
    --color=spinner:#f6c177,info:#9ccfd8
    --color=pointer:#c4a7e7,marker:#eb6f92,prompt:#908caa"
  ;;
rose-pine-dawn)
  export FZF_DEFAULT_OPTS=$FZF_DEFAULT_OPTS"
    --color=fg:#797593,bg:#faf4ed,hl:#d7827e
    --color=fg+:#575279,bg+:#f2e9e1,hl+:#d7827e
    --color=border:#dfdad9,header:#286983,gutter:#faf4ed
    --color=spinner:#ea9d34,info:#56949f
    --color=pointer:#907aa9,marker:#b4637a,prompt:#797593
    --color=light"
  ;;
catppuccin-mocha)
  export FZF_DEFAULT_OPTS=$FZF_DEFAULT_OPTS"
    --color=bg+:#313244,bg:${DOTFILES_FZF_BG:--1},spinner:#F5E0DC,hl:#F38BA8
    --color=fg:#CDD6F4,header:#F38BA8,info:#CBA6F7,pointer:#F5E0DC
    --color=marker:#B4BEFE,fg+:#CDD6F4,prompt:#CBA6F7,hl+:#F38BA8
    --color=selected-bg:#45475A
    --color=border:#6C7086,label:#CDD6F4"
  ;;
catppuccin-latte)
  export FZF_DEFAULT_OPTS=$FZF_DEFAULT_OPTS"
    --color=bg+:#CCD0DA,bg:#EFF1F5,spinner:#DC8A78,hl:#D20F39
    --color=fg:#4C4F69,header:#D20F39,info:#8839EF,pointer:#DC8A78
    --color=marker:#7287FD,fg+:#4C4F69,prompt:#8839EF,hl+:#D20F39
    --color=selected-bg:#BCC0CC
    --color=border:#9CA0B0,label:#4C4F69"
  ;;
esac

export FZF_DEFAULT_OPTS=$(cat <<- FZF_DEFAULT_OPTS
  ${FZF_DEFAULT_OPTS}
	--border=rounded
  --prompt='❯ '
  --margin=1
	--info=inline-right
	--height=100%
	--bind='ctrl-c:cancel'
	--ansi
  --cycle
	--bind='ctrl-s:toggle-all'
  --bind='ctrl-/:clear-selection'
	--bind='ctrl-c:cancel'
  --tmux=center,90%,70%
FZF_DEFAULT_OPTS
)

# Use the CLI ripgrep to respect ignore files (like '.gitignore'),
# display hidden files, and exclude the '.git' directory.
export FZF_DEFAULT_COMMAND='rg --files --hidden --glob "!.git"'

[[ -z "$DOTFILES_NO_FZF_SOURCE" ]] && command -v fzf &>/dev/null && source <(fzf --zsh)
