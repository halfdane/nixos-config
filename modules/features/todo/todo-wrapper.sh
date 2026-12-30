#!/usr/bin/env bash

if (( $# == 0 )); then
    [[ -z ${TODO_HINTS:-} ]] || printf '%s\n' "$TODO_HINTS"
    echo "All commands: todo -h"
    set -- ls
fi

exec todo.sh "$@"
