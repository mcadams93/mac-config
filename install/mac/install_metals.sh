#!/usr/bin/env zsh
set -e

# Install Coursier (Scala artifact fetcher, needed for metals LSP)
brew install coursier/formulas/coursier

# Install metals via coursier
cs install metals

echo "metals installed at: $(which metals 2>/dev/null || echo '~/.local/share/coursier/bin/metals')"
echo "Ensure ~/.local/share/coursier/bin is on PATH"
