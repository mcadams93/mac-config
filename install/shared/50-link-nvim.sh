#!/usr/bin/env zsh
set -e
git_root=${0:a:h:h:h}
nvim_dir="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
overlay_dir="${XDG_CONFIG_HOME:-$HOME/.config}/nvim-overlay"

# Link shared nvim as ~/.config/nvim
ln -sfn "${git_root}/shared/nvim" "$nvim_dir"

# Create overlay directory for mac-specific plugins
mkdir -p "${overlay_dir}/lua/plugins/lsp"
ln -sfn "${git_root}/mac/nvim/overlay.lua" "${overlay_dir}/lua/plugins/mac_overlay.lua"
ln -sfn "${git_root}/mac/nvim/plugins/obsidian.lua" "${overlay_dir}/lua/plugins/obsidian.lua"
ln -sfn "${git_root}/mac/nvim/plugins/lsp/mac.lua" "${overlay_dir}/lua/plugins/lsp/mac.lua"
