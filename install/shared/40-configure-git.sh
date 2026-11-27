#!/usr/bin/env zsh
set -e
git_root=${0:a:h:h:h}

# Add fuzzy-aliases include (idempotent)
target="${git_root}/shared/git/fuzzy-aliases.gitconfig"
if ! git config --global --get-all include.path 2>/dev/null | grep -qF "$target"; then
  git config --global --add include.path "$target"
fi

# Set global gitignore
git config --global core.excludesfile "${git_root}/shared/git/.gitignore"
