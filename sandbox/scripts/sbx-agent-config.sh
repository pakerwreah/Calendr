#!/bin/sh
set -eu

NAME=$1
AGENT=$2

# Copy skills from each agent in the host
sbx skills import --force

script_dir=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)

if [ "$AGENT" = "opencode" ]; then
    sh "$script_dir/sbx-opencode-config.sh" "$NAME"
fi
