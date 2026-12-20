#!/bin/zsh
set -eu
cd "$(dirname "$0")"
app="$PWD/dist/Romani ite domum.app"
if [[ ! -d "$app" && -d "$PWD/dist/Alderwake.app" ]]; then
    app="$PWD/dist/Alderwake.app"
fi
if [[ ! -d "$app" ]]; then
    scripts/setup
    scripts/package --headless
fi
open "$app"
