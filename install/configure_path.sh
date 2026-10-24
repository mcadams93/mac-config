#! /usr/bin/env bash

git_root=$(git rev-parse --show-toplevel)

if ! grep --fixed-strings --quiet "PATH=${git_root}/bin\${PATH:+:\$PATH}" "$HOME/.bashrc"; then
  echo $'\n'"export PATH=${git_root}/bin\${PATH:+:\$PATH}" >> "$HOME/.bashrc"
  echo "Added <git_root>/bin to PATH"
fi

if ! grep --fixed-strings --quiet "path+=(${git_root}/bin)" "$HOME/.zshrc"; then
  echo $'\n'"export PATH=${git_root}/bin\${PATH:+:\$PATH}" >> "$HOME/.zshrc"
  echo "Added <git_root>/bin to path in .zshrc"
fi
