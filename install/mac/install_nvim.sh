#! /usr/bin/env bash

brew install nvim
brew install tree-sitter-cli
brew install ripgrep
brew install wget curl unzip gzip
brew install luarocks
luarocks install jsregexp

# Symlink handled by install/shared/50-link-nvim.sh
