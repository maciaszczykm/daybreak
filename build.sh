#!/bin/zsh
# Build Daybreak.app into a folder: ./build.sh <folder> [--universal]
# --universal builds for Apple silicon and Intel both, as a release is; without it, for this Mac.
# The justfile's build recipe and the Release workflow both call this. It touches nothing
# outside that folder and its own .build.
set -euo pipefail

if (( $# < 1 || $# > 2 )) || [[ ${2:---universal} != --universal ]]; then
  echo "Usage: ./build.sh <folder> [--universal]" >&2
  exit 1
fi

src=${0:A:h}
app=$1/Daybreak.app

# SwiftPM's own sandbox cannot start inside another one, and the package has nothing to keep in one:
# no dependencies and no build plugins.
flags=(--package-path $src -c release --disable-sandbox)
(( $# == 2 )) && flags+=(--arch arm64 --arch x86_64)
swift build $flags

# The language folders are empty: the text is in Sources/Daybreak/Language.swift. They let macOS
# offer both languages for the app.
mkdir -p $app/Contents/MacOS $app/Contents/Resources/{en,pl}.lproj
cp $src/Info.plist $app/Contents/Info.plist
cp $src/assets/AppIcon.icns $app/Contents/Resources/AppIcon.icns  # drawn by scripts/icon.swift
cp $src/LICENSE $app/Contents/Resources/LICENSE  # the license asks to go with every copy
# The old binary is taken away first, not written over: a copy of the app that is running keeps
# the file it started from, where writing over it would have macOS kill it.
rm -f $app/Contents/MacOS/Daybreak
cp "$(swift build $flags --show-bin-path)/Daybreak" $app/Contents/MacOS/Daybreak
# The hardened runtime keeps other programs from loading their code into Daybreak.
codesign --force --options runtime --sign - $app

echo "Built $app"
