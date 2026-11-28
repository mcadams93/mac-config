#! /usr/bin/zsh

config_dir="${0:a:h}"

# Set the directory we want to store Zinit and plugins
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

# Download Zinit, if it's not there yet
if [ ! -d "$ZINIT_HOME" ]; then
  mkdir -p "$(dirname $ZINIT_HOME)"
  git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

# Load Zinit
source "${ZINIT_HOME}/zinit.zsh"

zstyle ':completion:*' use-cache on

mkdir -p ~/.cache
zstyle ':completion:*' cache-path ~/.cache/zsh-completion

# Load completions
autoload -Uz compinit && compinit

# Recommended by zinit; improves shell startup time
zinit cdreplay -q 

# zinit light zsh-users/zsh-syntax-highlighting
zinit light zdharma-continuum/fast-syntax-highlighting
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions
zinit light Aloxaf/fzf-tab
zinit light zdharma-continuum/zinit-annex-linkman

# Install Starship prompt
zinit ice as"command" from"gh-r" \
          atclone"./starship init zsh > init.zsh; ./starship completions zsh > _starship" \
          atpull"%atclone" src"init.zsh"
zinit light starship/starship

zinit ice as"command" from"gh-r" lman mv"bat*/autocomplete/bat.zsh -> _bat" pick"bat*/bat"
zinit light sharkdp/bat

zinit ice as"command" from"gh-r" lman pick"delta*/delta" \
          atclone'mkdir -p "$HOME/.local/bin"; ln -sfn "$PWD"/delta-*/delta "$HOME/.local/bin/delta"' \
          atpull"%atclone"
zinit light dandavison/delta
# Oh-my-zsh plugins
# zinit snippet OMZP::git

# zsh autosuggestions configuration
ZSH_AUTOSUGGEST_STRATEGY=(history completion)

# Keybinding
bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward

# These characters are considered part of a word
WORDCHARS='*?[]~=&;!#$%^(){}<>'

# Only use terminal colors for LS_COLORS (used by ls and others)
export LS_COLORS='di=34:ln=35:so=32:pi=33:ex=31:bd=34;46:cd=34;43:su=30;41:sg=30;46:tw=30;42:ow=30;43'

# History
HISTSIZE=5000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
HISTDUP=erase                # Erase duplicates in history file
setopt appendhistory         # Append to history instead of overwriting it
setopt sharehistory          # Share history across sessions

setopt hist_ignore_all_dups  # Do not store duplicates
setopt hist_save_no_dups
setopt hist_ignore_dups
setopt hist_find_no_dups

# Completion styling


# force zsh not to show completion menu, which allows fzf-tab to capture the unambiguous prefix
zstyle ':completion:*' menu no
zstyle ':completion:*' menu select  # Show selection in menu

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'

# zstyle ':completion:*' group-name ''
# zstyle ':completion:*:*:*:*:descriptions' format '%F{green}[%d]%f'
# set descriptions format to enable group support
# NOTE: don't use escape sequences here, fzf-tab will ignore them
zstyle ':completion:*:*:*:*:descriptions' format '[%d]'

alias ls='ls --color'
# preview directory's content with eza when completing cd
# zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
# zstyle ':fzf-tab:complete:git:add' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:git-add:options' fzf-preview ''
zstyle ':fzf-tab:complete:git-switch:argument-1' fzf-preview 'git log --color=always --pretty=oneline --abbrev-commit $word --'
zstyle ':fzf-tab:complete:*' fzf-min-height 24

# set list-colors to enable filename colorizing
# ma: selection background color
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS} "ma=48;5;0"

# Open fzf in a tmux popup
# zstyle ':fzf-tab:*' fzf-command ftb-tmux-popup
zstyle ':fzf-tab:*' switch-group '<' '>'

# Exports

export COLORSCHEME=catppuccin-mocha
export LIGHT_COLORSCHEME=0

case "$COLORSCHEME" in
  catppuccin-latte)
    export BAT_THEME="Catppuccin Latte"
    ;;
  catppuccin-frappe)
    export BAT_THEME="Catppuccin Frappe"
    ;;
  catppuccin-macchiato)
    export BAT_THEME="Catppuccin Macchiato"
    ;;
  *)
    export BAT_THEME="Catppuccin Mocha"
    ;;
esac

# First shell after installing Catppuccin bat themes: rebuild syntect cache.
bat_cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/bat"
if command -v bat >/dev/null && [[ ! -f "$bat_cache_dir/.catppuccin-themes" ]]; then
  mkdir -p "$bat_cache_dir"
  bat cache --build
  touch "$bat_cache_dir/.catppuccin-themes"
fi

# Additional configs

source "${config_dir}/fzf.zsh"
source "${config_dir}/fzf_git.zsh"
command -v bazel &>/dev/null && source "${config_dir}/fzf_bazel.zsh"
source "${config_dir}/gt.zsh"

# PATH

path=("$HOME/.local/bin" $path)
path=("$HOME/go/bin" $path)

# Zoxide
command -v zoxide &>/dev/null && eval "$(zoxide init zsh --cmd cd)"

# Platform overlays — probed, optional.
for overlay in \
    "$HOME/.config/dotfiles-overlay/zsh/overlay.zsh" \
    "$HOME/.local/share/madams-setup/config/overlay.zsh"; do
  [[ -r "$overlay" ]] && source "$overlay"
done
