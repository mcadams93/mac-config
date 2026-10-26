#! /usr/bin/env bash

brew install --cask nikitabobko/tap/aerospace

git_root=$(git rev-parse --show-toplevel)
ln -s "$git_root/dotfiles/aerospace" ~/.config
