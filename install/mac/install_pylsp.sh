#!/usr/bin/env zsh
set -e

# Install pipx if not present
command -v pipx &>/dev/null || brew install pipx

# Install Python LSP server and ruff linter via pipx
pipx install python-lsp-server
pipx inject python-lsp-server ruff

echo "pylsp installed at: $(which pylsp 2>/dev/null)"
echo "ruff installed at: $(which ruff 2>/dev/null)"
