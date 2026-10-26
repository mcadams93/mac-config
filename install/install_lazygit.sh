#! /usr/bin/env bash

repos_dir="$HOME/repos"
lazygit_dir="$repos_dir/lazygit"

if [[ ! -d $repos_dir ]]; then
  mkdir "$repos_dir"
fi

if [[ ! -d $lazygit_dir ]]; then
  git clone https://github.com/jesseduffield/lazygit.git "$lazygit_dir"
fi

pushd "$lazygit_dir"

go install

popd # lazygit_dir
