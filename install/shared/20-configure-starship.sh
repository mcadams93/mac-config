#!/usr/bin/env zsh
set -e
git_root=${0:a:h:h:h}
ln -sfn "${git_root}/shared/zsh/starship.toml" "${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml"
