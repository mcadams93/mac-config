#!/usr/bin/env zsh
set -e
git_root=${0:a:h:h:h}

# Add madams.gitconfig include (idempotent)
target="${git_root}/mac/git/madams.gitconfig"
if ! git config --global --get-all include.path 2>/dev/null | grep -qF "$target"; then
  git config --global --add include.path "$target"
fi

# Convenience symlink so ~/.gitignore is discoverable
ln -sfn "${git_root}/shared/git/.gitignore" "$HOME/.gitignore"
