#!/usr/bin/env zsh
set -e

# Install Python LSP server via pipx (PEP 668 blocks system-wide pip installs)
pipx install python-lsp-server

# Inject ruff linter into the pylsp venv
pipx inject python-lsp-server ruff

# Also install ruff standalone for CLI usage
pipx install ruff

echo "pylsp installed at: $(which pylsp 2>/dev/null)"
echo "ruff installed at: $(which ruff 2>/dev/null)"
