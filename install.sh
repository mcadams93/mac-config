#! /usr/bin/env zsh

# This directory
git_root=${0:a:h}

# Run all scripts in install/
for script in ${git_root}/install/*; do
  # Run script
  echo "Run '$script'"
  "$script"
done

