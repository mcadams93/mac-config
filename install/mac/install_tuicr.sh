#! /usr/bin/env bash

# tuicr for reviewing
brew install tuicr

git_root=$(git rev-parse --show-toplevel)
ln -sfn "$git_root/mac/tuicr" ~/.config/tuicr

