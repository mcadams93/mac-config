#! /usr/bin/env bash

# GH CLI
brew install gh
# gh-dash
gh extension install dlvhdr/gh-dash

git_root=$(git rev-parse --show-toplevel)

ln -sfn "$git_root/mac/gh-dash" ~/.config/gh-dash
