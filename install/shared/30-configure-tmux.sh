#!/usr/bin/env zsh
set -e
git_root=${0:a:h:h:h}
ln -sfn "${git_root}/shared/tmux/.tmux.conf" "$HOME/.tmux.conf"
