#!/usr/bin/env bash
set -u

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
wrapper=$script_dir/todo-wrapper.sh

if ! command -v todo.sh > /dev/null; then
    echo "todo.sh is not in PATH"
    exit 1
fi

workdir=$(mktemp -d)
trap 'rm -rf "$workdir"' EXIT

failures=0
case_number=0

new_case() {
    case_number=$((case_number + 1))
    todo_dir=$workdir/case$case_number/todo
    config=$workdir/case$case_number/config
    mkdir -p "$todo_dir"
    printf 'export TODO_DIR=%s\n' "$todo_dir" > "$config"
}

assert_equals() {
    if [[ $2 != "$3" ]]; then
        failures=$((failures + 1))
        printf 'FAIL: %s\n  expected: %s\n  actual:   %s\n' "$1" "$3" "$2"
    fi
}

run_wrapper() {
    TODOTXT_CFG_FILE=$config bash "$wrapper" "$@"
}

new_case
printf 'Open item +retro\n' > "$todo_dir/todo.txt"
output=$(TODO_HINTS= run_wrapper)
assert_equals "bare todo without hints points to todo -h" "$(printf '%s\n' "$output" | sed -n 1p)" "All commands: todo -h"
assert_equals "bare todo without hints prints the list" "$(printf '%s\n' "$output" | sed -n 2p)" "1 Open item +retro"

new_case
printf 'Open item +retro\n' > "$todo_dir/todo.txt"
output=$(TODO_HINTS=$(printf 'first hint\nsecond hint') run_wrapper)
assert_equals "bare todo prints the hints above the pointer" "$(printf '%s\n' "$output" | sed -n 1,3p)" \
    "$(printf 'first hint\nsecond hint\nAll commands: todo -h')"
assert_equals "bare todo prints the list after the hints" "$(printf '%s\n' "$output" | sed -n 4p)" "1 Open item +retro"

new_case
printf 'Open item\n' > "$todo_dir/todo.txt"
assert_equals "todo with arguments prints no hint" "$(TODO_HINTS='a hint' run_wrapper ls | sed -n 1p)" "1 Open item"

if ((failures > 0)); then
    printf '%d failure(s)\n' "$failures"
    exit 1
fi
printf 'all %d cases passed\n' "$case_number"
