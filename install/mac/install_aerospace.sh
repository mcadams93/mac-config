#! /usr/bin/env bash

brew install --cask nikitabobko/tap/aerospace

git_root=$(git rev-parse --show-toplevel)
ln -sfn "$git_root/mac/aerospace" ~/.config/aerospace
