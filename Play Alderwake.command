#!/bin/zsh
set -eu
cd "$(dirname "$0")"
if [[ ! -x dist/Alderwake.app/Contents/MacOS/Alderwake ]]; then
    scripts/setup
    scripts/package
fi
open "$PWD/dist/Alderwake.app"
