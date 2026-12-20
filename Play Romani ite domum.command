#!/bin/zsh
set -eu
cd "$(dirname "$0")"
app="$PWD/dist/Romani ite domum.app"
if [[ ! -d "$app" ]]; then
    scripts/setup
    scripts/package --headless
fi
open "$app"
