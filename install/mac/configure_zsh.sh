#!/usr/bin/env zsh
set -e

# Mac-specific zsh overlay (eza alias, etc.)
# Shared init.zsh sourcing and starship symlink are handled by
# install/shared/10-configure-zsh.sh and install/shared/20-configure-starship.sh
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
overlay_dir="$config_dir/dotfiles-overlay/zsh"
overlay_file="$overlay_dir/overlay.zsh"
if [[ ! -f "$overlay_file" ]]; then
  mkdir -p "$overlay_dir"
  cat > "$overlay_file" << 'OVERLAY'
# Mac-specific zsh overlay
alias ls="eza --color=always --long --git --no-filesize --icons=always --no-time --no-user --no-permissions"
OVERLAY
  echo "Created mac zsh overlay at $overlay_file"
else
  echo "Mac zsh overlay already exists at $overlay_file (not overwriting)"
fi
