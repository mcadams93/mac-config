#!/usr/bin/env zsh
set -e
git_root=${0:a:h:h:h}

zshrc="$HOME/.zshrc"

# Ensure brew is on PATH (before anything that uses brew-installed tools)
brew_line='eval "$(/opt/homebrew/bin/brew shellenv)"'
if ! grep -qF "$brew_line" "$zshrc" 2>/dev/null; then
  echo "$brew_line" >> "$zshrc"
fi

# Add mac-config bin to PATH
path_line="export PATH=${git_root}/bin\${PATH:+:\$PATH}"
if ! grep -qF "$path_line" "$zshrc" 2>/dev/null; then
  echo "$path_line" >> "$zshrc"
fi
