#! /usr/bin/zsh

function _git_add_completion() {
  git diff --name-only
  print -P -n '%F{red}'  # Highlight in red
  git ls-files --exclude-standard --others --directory
}

git_add_preview=$(cat <<PREVIEW
	if git ls-files --error-unmatch {} &> /dev/null; then
	  git diff --color=always --ignore-all-space -- {} | delta --paging=never --side-by-side=false
    # bat --diff --color=always {}
	elif [[ -d {} ]]; then
	  ls --color=always {}
	else
	  # bat --color=always {}
    cat {}
	fi
PREVIEW
)

function _git_restore_staged_completion() {
  git diff --staged --name-only
}

git_restore_staged_preview=$(cat <<PREVIEW
	git diff --staged --color=always --ignore-all-space -- {} | delta --paging=never --side-by-side=false
PREVIEW
)

_fzf_complete_git() {
  local args="$@"
  if [[ $args == 'git add'* ]]; then
    _fzf_complete --ansi --multi --reverse --tmux '90%,80%' --preview-window=up,60%,~3 --prompt="Files> " \
      --preview="$git_add_preview" -- "$@" \
      < <(_git_add_completion)
  elif [[ $args == 'git restore'* ]] && [[ $args =~ '--staged' ]]; then
    _fzf_complete --ansi --multi --reverse --tmux '90%,80%' --prompt="Files> " \
      --preview="$git_restore_staged_preview" -- "$@" \
      < <(_git_restore_staged_completion)
  else
    eval "zle ${fzf_default_completion:-expand-or-complete}"
  fi
}
