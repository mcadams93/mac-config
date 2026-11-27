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

# Symlink handled by install/shared/30-configure-tmux.sh

