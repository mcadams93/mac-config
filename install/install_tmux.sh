#! /usr/bin/env bash

brew install tmux

repos_dir="$HOME/repos"
catppuccin_dir="$repos_dir/tmux/plugins/catppuccin"

if [[ ! -d $repos_dir ]]; then
  mkdir "$repos_dir"
fi

if [[ ! -d $catppuccin_dir ]]; then
  git clone -b v2.1.3 https://github.com/catppuccin/tmux.git "$catppuccin_dir"
fi

# Symlink config files
git_root=$(git rev-parse --show-toplevel)

ln -s "${git_root}/config/dotfiles/tmux/.tmux.conf" "$HOME/.tmux.conf"
echo "Created symlink '$HOME/.tmux.conf'"

