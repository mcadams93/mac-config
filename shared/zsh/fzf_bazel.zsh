#! /usr/bin/zsh

_fzf_complete_bazel() {
  local args="$@"
  if [[ $args =~ '^bazel\s+(build|test|run)\b' ]]; then
    local target_kind

    if [[ $args =~ '^bazel\s+test\b' ]]; then
      # Only display test targets
      target_kind="_test"
    fi

    local tmp_file=$(mktemp "/tmp/fzf_bazel.XXXXXX")
    _fzf_complete --ansi --reverse \
      --prompt="Target ❯ " \
      --multi \
      --preview-window down,30%,follow,wrap,border-top \
      --bind="load:preview(cat $tmp_file)" \
      --bind="start:preview(tail -f $tmp_file)" \
      --bind="ctrl-d:preview-half-page-down,ctrl-u:preview-half-page-up" \
      --border-label="┤ Pick  Bazel target ├" \
      -- "$@" \
      < <(rg --files -t bazel | rg "BUILD.bazel" --replace '...' && bazel query --color=yes --keep_going "kind(\"$target_kind\", ...)" 2>> $tmp_file)
    rm $tmp_file
  elif [[ $args =~ '^bazel\s+(query)\b' ]]; then
    _fzf_complete --ansi --reverse \
      --prompt="Targets ❯ " \
      --multi \
      --border-label="┤ Pick  Bazel targets ├" \
      -- "$@" \
      < <(rg --files -t bazel | rg "BUILD.bazel" --replace '...')
    rm $tmp_file
  else
    eval "zle ${fzf_default_completion:-expand-or-complete}"
  fi
}
