#! /usr/bin/env bash

brew install --cask wezterm

git_root=$(git rev-parse --show-toplevel)
ln -s "$git_root/dotfiles/wezterm" ~/.config
