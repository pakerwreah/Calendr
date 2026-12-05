#!/bin/sh
set -eu

NAME=$1

src="$HOME/.config/opencode"
dest="/home/agent/.config/opencode"

sbx exec "$NAME" mkdir -p "$dest"

if [ -f "$src/AGENTS.md" ]; then
    sbx cp "$src/AGENTS.md" "$NAME:$dest/AGENTS.md"
fi

if [ -d "$src/commands" ]; then
    sbx cp "$src/commands" "$NAME:$dest/"
fi
