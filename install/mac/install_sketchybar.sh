#! /usr/bin/env bash

brew tap FelixKratz/formulae
brew install sketchybar
brew install --cask font-sketchybar-app-font
brew install font-sf-pro
brew install --cask sf-symbols
brew install nowplaying-cli

git_root=$(git rev-parse --show-toplevel)
ln -sfn "$git_root/mac/sketchybar" ~/.config/sketchybar

