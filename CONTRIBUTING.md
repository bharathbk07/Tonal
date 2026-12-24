# Contributing

Thanks for helping improve Tonal. Issues and pull requests are welcome. Keep changes small and focused, and explain the problem, design and verification.

1. Fork and clone the repository; create a feature branch.
2. Follow platform-native conventions (Java for Android; Swift/Objective-C++ for macOS). Do not introduce unnecessary libraries or network permissions.
3. Run the relevant platform checks: [Android build guide](docs/BUILD.md); [macOS testing](macos/docs/TESTING.md).
4. For UI changes, check both themes, font scaling, small screens, keyboard interactions and USB-disconnected states.
5. For protocol changes, include reproducible packet fixtures, negative cases and evidence from a known device. Any proposed hardware tests must preserve exact backups, require explicit consent, and be performed with playback paused and IEMs removed.
6. Open a pull request with a summary, tests and limitations. Do not include account credentials, USB serial numbers, personal backups or device logs with identifiers.

Do not broaden the write register allowlist, loosen gain limits, add firmware/flash writes or bypass matching readback without a separately reviewed design. Synthetic test success is not physical hardware validation.

Contributions are accepted under Apache-2.0; only submit content you are entitled to license.
