#! /usr/bin/env bash

# Change to this scripts directory
cd `dirname "${BASH_SOURCE[0]}"`

git_root=$(git rev-parse --show-toplevel)

if ! grep --fixed-strings --quiet "source ${git_root}/config/zsh/init.zsh" "$HOME/.zshrc"; then
  echo $'\n'"source ${git_root}/config/zsh/init.zsh" >> "$HOME/.zshrc"
  echo "Sourcing config/zsh/init.zsh from ~/.zshrc"
fi

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
ln -s "${git_root}/config/zsh/starship.toml" "$config_dir/starship.toml"
echo "Created soft link '\$XDG_CONFIG_HOME/starship.toml'"

