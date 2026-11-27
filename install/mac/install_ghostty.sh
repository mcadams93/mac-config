#! /usr/bin/env bash

brew install --cask ghostty

git_root=$(git rev-parse --show-toplevel)
ln -sfn "$git_root/mac/ghostty" ~/.config/ghostty
