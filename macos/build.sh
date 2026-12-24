#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build/Tonal.app/Contents/MacOS
clang++ -std=c++17 -fobjc-arc -O2 -mmacosx-version-min=14.2 -c Engine.mm -o build/Engine.o
clang++ -std=c++17 -fobjc-arc -O2 -mmacosx-version-min=14.2 -c DAC.mm -o build/DAC.o
swiftc -parse-as-library -O -target arm64-apple-macos14.2 -import-objc-header Engine.h Tonal.swift DACView.swift StudioUI.swift build/Engine.o build/DAC.o -framework IOKit -framework CoreAudio -framework AudioUnit -framework AudioToolbox -framework SwiftUI -framework AppKit -lc++ -o build/Tonal.app/Contents/MacOS/Tonal
mkdir -p build/Tonal.app/Contents/Resources
cp assets/device_art.png build/Tonal.app/Contents/Resources/device_art.png
cp assets/Tonal.icns build/Tonal.app/Contents/Resources/Tonal.icns
cp Info.plist build/Tonal.app/Contents/Info.plist
codesign --force --sign - build/Tonal.app
build/Tonal.app/Contents/MacOS/Tonal --selftest
