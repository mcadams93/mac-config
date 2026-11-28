#!/usr/bin/env zsh
set -e

# Install LLVM (includes clangd) via Homebrew
# The system clangd from Xcode works but the brew version is more current
brew install llvm

echo "clangd installed. Brew LLVM clangd is at: $(brew --prefix llvm)/bin/clangd"
echo "To use brew clangd over system clangd, ensure $(brew --prefix llvm)/bin is on PATH"
echo "or configure nvim to use the full path."
