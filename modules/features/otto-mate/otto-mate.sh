#!/usr/bin/env bash

MAX_SINCE_DAYS=7

fail() {
    echo "otto-mate: $*" >&2
    exit 1
}

usage() {
    cat <<'EOF'
    otto-mate help
    otto-mate since
    otto-mate add "LINE"
    otto-mate finish
EOF
}

print_since() {
    local earliest modified
    earliest=$(($(date +%s) - MAX_SINCE_DAYS * 86400))
    modified=$(stat -c %Y "$todo_dir/.last-extraction" 2>/dev/null) || modified=$earliest
    (( modified < earliest )) && modified=$earliest
    date -u -d "@$modified" +%Y-%m-%dT%H:%M:%SZ
}

add_candidate() {
    local line=$1 priority= rest date text entry
    (( $# == 1 )) || fail 'usage: otto-mate add "LINE"'
    [[ $line != *$'\n'* ]] || fail "line must be a single line"
    line=${line#"${line%%[![:space:]]*}"}
    line=${line%"${line##*[![:space:]]}"}
    [[ -n $line ]] || fail "line is empty"
    [[ $line != "x "* ]] || fail "line is a done item"
    rest=$line
    if [[ $line =~ ^(\([A-Z]\))([[:space:]]+(.*))?$ ]]; then
        priority="${BASH_REMATCH[1]} "
        rest=${BASH_REMATCH[3]}
    fi
    date=$(date +%F)
    text=$rest
    if [[ $rest =~ ^([0-9]{4}-[0-9]{2}-[0-9]{2})([[:space:]]+(.*))?$ ]]; then
        date=${BASH_REMATCH[1]}
        text=${BASH_REMATCH[3]}
    fi
    [[ -n $text ]] || fail "line has no text"
    entry="$priority$date $text"
    warn_about_similar_items "$text"
    "${TODO_FULL_SH:?TODO_FULL_SH is not set}" -T add "$entry" > /dev/null
    grep -qxF -- "$entry" "$todo_dir/todo.txt" 2> /dev/null || fail "cannot add the item"
    echo "added: $entry"
}

item_text() {
    local rest=$1
    if [[ $rest =~ ^\([A-Z]\)[[:space:]]+(.*)$ ]]; then
        rest=${BASH_REMATCH[1]}
    fi
    if [[ $rest =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}[[:space:]]+(.*)$ ]]; then
        rest=${BASH_REMATCH[1]}
    fi
    printf '%s' "$rest"
}

warn_about_similar_items() {
    local text=$1 url='' word line existing existing_url number=0
    for word in $text; do
        [[ $word == url:* ]] && url=$word
    done
    [[ -f $todo_dir/todo.txt ]] || return 0
    while IFS= read -r line || [[ -n $line ]]; do
        number=$((number + 1))
        [[ -z ${line//[[:space:]]/} || $line == "x "* ]] && continue
        existing=$(item_text "$line")
        existing_url=
        for word in $existing; do
            [[ $word == url:* ]] && existing_url=$word
        done
        if [[ $existing == "$text" || -n $url && $existing_url == "$url" ]]; then
            echo "otto-mate: warning: similar item exists as $number: $line" >&2
        fi
    done < "$todo_dir/todo.txt"
}

finish_extraction() {
    touch "$todo_dir/.last-extraction" || fail "cannot touch .last-extraction"
    echo "recorded extraction"
}

case ${1:-} in
    usage | shorthelp)
        usage
        exit 0
        ;;
esac

shift
subcommand=${1:-}
shift

if [[ $subcommand == help ]]; then
    cat "$(dirname "$0")/otto-mate-guide.md"
    exit 0
fi

todo_dir=${TODO_DIR:?TODO_DIR is not set}

case $subcommand in
    since)
        print_since
        ;;
    add)
        add_candidate "$@"
        ;;
    finish)
        finish_extraction
        ;;
    *)
        usage >&2
        exit 1
        ;;
esac
