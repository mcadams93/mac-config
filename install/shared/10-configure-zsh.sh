#!/usr/bin/env zsh
set -e
git_root=${0:a:h:h:h}  # install/shared/ -> mac-config root

zshrc="$HOME/.zshrc"
new_source="source \"${git_root}/shared/zsh/init.zsh\""

# Remove old source line from pre-restructure layout
if [[ -f "$zshrc" ]]; then
  sed -i '' '/mac-config\/config\/zsh\/init\.zsh/d' "$zshrc"
fi

# Add new source line if not present
if ! grep -qF "$new_source" "$zshrc" 2>/dev/null; then
  echo "$new_source" >> "$zshrc"
fi
