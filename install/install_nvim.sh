#! /usr/bin/env bash

brew install nvim
brew install tree-sitter-cli
brew install ripgrep
brew install wget curl unzip gzip
brew install luarocks
luarocks install jsregexp

git_root=$(git rev-parse --show-toplevel)
ln -s "$git_root/config/nvim" ~/.config
