#!/usr/bin/env zsh
set -e

# Install Coursier (Scala artifact fetcher)
brew install coursier/formulas/coursier

# Install Java 17 (required by Metals 1.0.0+)
cs java --jvm temurin:17 --setup
echo "Java 17 home: $(cs java-home --jvm temurin:17)"

# Install Metals LSP server
cs install metals

echo "metals installed at: $(which metals 2>/dev/null || echo 'check coursier bin on PATH')"
