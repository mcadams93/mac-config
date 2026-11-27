#! /usr/bin/env bash

brew install --cask ghostty

git_root=$(git rev-parse --show-toplevel)
ln -s "$git_root/config/ghostty" ~/.config
