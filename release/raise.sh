#!/bin/bash
# After a release: bash release/raise.sh <version> <file name> <size in bytes>
# It writes the release into the landing page and the roadmap, for whoever gets no answer from
# GitHub, and raises config/version to the next one.
set -euo pipefail
cd "$(dirname "$0")/.."
IFS=. read -r A B C <<<"$1"
sed -i "s#releases/download/v[^\"]*-windows\.exe#releases/download/v$1/$2#g
s/Version [0-9.]*, [0-9]* MB/Version $1, $((($3 + 500000) / 1000000)) MB/g" docs/index.html
sed -i "s/[0-9.]* at the moment, with a landing page/$1 at the moment, with a landing page/" ROADMAP.md
sed -i "s/^config\/version=.*/config\/version=\"$A.$B.$((C + 1))\"/" project.godot
