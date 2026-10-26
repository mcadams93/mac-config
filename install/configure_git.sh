#! /usr/bin/env bash

dir=$(dirname "$0")
git_root=$(git rev-parse --show-toplevel)
include_paths=$(git config --global --get-all include.path)

if ! grep 'madams.gitconfig' <<< "$include_paths" > /dev/null; then
	echo "add include \`config/git/madams.gitconfig\`"
	git config --global --add include.path "$git_root/config/git/madams.gitconfig"
fi

if ! grep 'fuzzy-aliases.gitconfig' <<< "$include_paths" > /dev/null; then
	echo "add include \`config/git/fuzzy-aliases.gitconfig\`"
	git config --global --add include.path "$git_root/config/git/fuzzy-aliases.gitconfig"
fi

echo "add push.default = current"
git config --global push.default current

echo "use nvim as default editor"
git config --global core.editor nvim

echo "set up global gitignore ~/.gitignore"
git config --global core.excludesfile ~/.gitignore

# Symlink .gitignore
ln -s "${git_root}/config/git/.gitignore" "$HOME/.gitignore"
echo "Created symlink '$HOME/.gitignore'"

