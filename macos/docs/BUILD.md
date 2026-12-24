# macOS build and release

Requirements: Apple Silicon Mac, macOS 14.2 or later (tested on MacBook Air M2, macOS 27.3), and Apple Command Line Tools for Xcode with Swift, clang++ and codesign. Install command-line tools using xcode-select --install if missing.

```sh
cd macos
./build.sh
```

The script builds the application, embeds original artwork and app icon, locally ad-hoc signs it and runs numeric tests. Output: macos/build/Tonal.app.

```sh
codesign --verify --strict --verbose=2 build/Tonal.app
build/Tonal.app/Contents/MacOS/Tonal --selftest
build/Tonal.app/Contents/MacOS/Tonal --ui-check
open build/Tonal.app
```

The layout check saves synthetic app renders under build/ui-checks and never starts system audio or hardware writes. Copy Tonal.app into Applications in Finder for Apps/Spotlight discovery. It starts with EQ disabled; macOS may prompt again for system-audio permission after rebuilding or moving the locally signed app.

General distribution requires a maintainer-controlled Developer ID signing and notarization process plus release checksums and physical tests. Never commit certificates, keys, credentials, recovery backups, app bundles or private device data. The repository supplies source, not a notarized release package.
