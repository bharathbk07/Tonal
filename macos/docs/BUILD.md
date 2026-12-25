# macOS build and release

Requirements: Apple Silicon Mac, macOS 14.2+ APIs (tested on a 13-inch M2 MacBook Air), and Apple Command Line Tools for Xcode with Swift, clang++ and codesign. Run `xcode-select --install` if the tools are missing.

```sh
cd macos
./build.sh
codesign --verify --deep --strict build/Tonal.app
build/Tonal.app/Contents/MacOS/Tonal --selftest
build/Tonal.app/Contents/MacOS/Tonal --ui-check
```

The build compiles and locally ad-hoc signs the application with its icon/artwork, and runs numeric checks without starting capture, playback or hardware writes. Offscreen UI checks save synthetic app images under `build/ui-checks`. The repository ships source, not notarized binaries.

## Install or update safely

1. Stop EQ, pause playback and quit any running Tonal instance. Do not interrupt a USB DAC hardware write. Preserve local settings and recovery files.
2. Copy the **new** `build/Tonal.app` into Applications using Finder and replace the previous installed version when prompted.
3. Move obsolete compiled backups and preview app bundles out of launchable locations (or archive them as non-app files). macOS LaunchServices can otherwise open an older bundle with the same bundle identifier. Do not delete your source or hardware recovery files.
4. Open the app specifically in Applications. Use Finder Get Info/About Tonal to check version 0.9.4. Confirm System EQ starts disabled and the intended output is selected.
5. If macOS asks for system-audio permission when you enable EQ, approve only if you trust the source you built. Do not disable Gatekeeper or grant microphone permission.

```sh
open /Applications/Tonal.app
```

If you keep a build copy outside Applications, open the intended path explicitly; avoid multiple registered Tonal bundles. For development-only testing before installation, `open build/Tonal.app` works, but quit the app first before replacing it.

## Release checks

- Run the [offline DSP, transport and UI tests](TESTING.md).
- Validate device eligibility, noise/glitches, input/output counters, and a listener-controlled low-volume reference comparison.
- Never include app bundles, signing credentials, USB serials, original/pending recovery files, profiles, local experiments or real device screenshots in public source.
- General distribution would require Developer ID signing, notarization, artifact checksums and wider physical acceptance testing; none of those is implied by this source release.

[Current release notes](RELEASE_v0.9.4.md).
