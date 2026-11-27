#!/usr/bin/env zsh
set -e
git_root=${0:a:h}

for dir in shared mac; do
  for script in "${git_root}/install/${dir}"/*.sh(N); do
    echo "→ Running ${script:t}"
    "$script"
  done
done

