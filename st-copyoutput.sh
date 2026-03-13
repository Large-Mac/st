#!/bin/sh
# Copy output of a recent command via dmenu.
# Requires: dmenu, xclip or xsel
# By Jaywalker and Luke, improved

# check dependencies
if ! command -v dmenu > /dev/null; then
    echo "st-copyout: dmenu not found" >&2
    exit 1
fi

if command -v xclip > /dev/null; then
    CLIP="xclip -selection clipboard"
elif command -v xsel > /dev/null; then
    CLIP="xsel --clipboard --input"
else
    echo "st-copyout: xclip or xsel required" >&2
    exit 1
fi

tmpfile=$(mktemp /tmp/st-cmd-output.XXXXXX)
trap 'rm -f "$tmpfile"' 0 1 2 15

# write stdin, strip null bytes
sed -n "w $tmpfile"
sed -i 's/\x0//g' "$tmpfile"

# detect prompt as first word of last non-empty line
ps1="$(grep "\S" "$tmpfile" | tail -n 1 | sed 's/^\s*//' | cut -d' ' -f1)"

[ -z "$ps1" ] && exit 0

# present commands in dmenu
chosen="$(grep -F "$ps1" "$tmpfile" | sed '$ d' | tac | \
    dmenu -p "Copy which command's output?" -i -l 10 | \
    sed 's/[^^]/[&]/g; s/\^/\\^/g')"

# exit silently if user cancelled dmenu
[ -z "$chosen" ] && exit 0

eps1="$(echo "$ps1" | sed 's/[^^]/[&]/g; s/\^/\\^/g')"

awk "/^$chosen$/{p=1;print;next} p&&/$eps1/{p=0};p" "$tmpfile" | \
    eval "$CLIP"
