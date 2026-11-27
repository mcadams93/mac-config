#! /usr/bin/env bash

repos_dir="$HOME/repos"
bat_themes_repo="$repos_dir/catppuccin-bat"
bat_config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/bat"
bat_themes_dir="$bat_config_dir/themes"
bat_cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/bat"

if [[ ! -d $repos_dir ]]; then
  mkdir "$repos_dir"
fi

if [[ ! -d $bat_themes_repo ]]; then
  git clone https://github.com/catppuccin/bat.git "$bat_themes_repo"
fi

mkdir -p "$bat_themes_dir"

for theme in "$bat_themes_repo"/themes/*.tmTheme; do
  dest="$bat_themes_dir/$(basename "$theme")"
  if [[ ! -e $dest ]]; then
    ln -sfn "$theme" "$dest"
    echo "Created symlink '$dest'"
  fi
done

# Rebuild the syntect cache so bat and delta pick up Catppuccin themes.
# Stamp is also checked from init.zsh on first shell start (bat may not be on
# PATH yet when this script runs during bootstrap).
if command -v bat >/dev/null 2>&1; then
  echo "rebuild bat theme cache"
  mkdir -p "$bat_cache_dir"
  bat cache --build
  touch "$bat_cache_dir/.catppuccin-themes"
fi
