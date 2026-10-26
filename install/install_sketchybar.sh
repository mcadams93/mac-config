#! /usr/bin/env bash

brew tap FelixKratz/formulae
brew install sketchybar
brew install --cask font-sketchybar-app-font
brew install font-sf-pro
brew install --cask sf-symbols

git_root=$(git rev-parse --show-toplevel)
ln -s "$git_root/dotfiles/sketchybar" ~/.config

