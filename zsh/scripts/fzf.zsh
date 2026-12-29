#!/usr/bin/env zsh

# Switch between Ripgrep mode and fzf filtering mode (CTRL-T)
state_dir=$(mktemp -d "${TMPDIR:-/tmp}/rg-fzf.XXXXXXXX") || exit 1
trap 'rm -rf -- "$state_dir"' EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

# Each switch swaps the current query with the other mode's last query.
export RG_FZF_QUERY_FILE="$state_dir/query"
: > "$RG_FZF_QUERY_FILE" || exit 1

RG_PREFIX="rg --column --line-number --no-heading --color=always --smart-case --"
INITIAL_QUERY="${*:-}"
fzf --ansi --disabled --query "$INITIAL_QUERY" \
    --bind "start:reload:$RG_PREFIX {q}" \
    --bind "change:reload:sleep 0.1; $RG_PREFIX {q} || true" \
    --bind 'ctrl-t:transform@
        if [[ $FZF_PROMPT == *ripgrep* ]]; then
            echo "unbind(change)+change-prompt(2. fzf> )+enable-search"
        else
            echo "rebind(change)+change-prompt(1. ripgrep> )+disable-search"
        fi
    @+transform-query:
        cat "$RG_FZF_QUERY_FILE" && printf %s "$FZF_QUERY" > "$RG_FZF_QUERY_FILE"' \
    --color "hl:-1:underline,hl+:-1:underline:reverse" \
    --prompt '1. ripgrep> ' \
    --delimiter : \
    --header 'CTRL-T: Switch between ripgrep/fzf' \
    --preview 'bat --color=always --highlight-line {2} -- {1}' \
    --preview-window 'up,60%,border-bottom,+{2}+3/3,~3' \
    --bind 'enter:become(nvim +{2} -- {1})'
