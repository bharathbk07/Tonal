# Build and release

## Requirements

- JDK 17; Android Studio or Gradle 8.9 with Android Gradle Plugin 8.7.3.
- Android SDK Platform 35 and corresponding build tools.
- Android 8.0+ phone with USB host support for physical verification.

Open the repository root as a single Android application module in Android Studio. Allow Gradle sync, install SDK components as prompted, then build the debug APK. Alternatively set `ANDROID_HOME` to your SDK path and run:

```sh
gradle assembleDebug
bash scripts/test.sh
```

No Gradle wrapper is currently included; install a compatible Gradle distribution. The code does not use third-party Android runtime dependencies. Gradle may need network access to download the Android plugin and build dependencies.

## Release

1. Update `versionCode` and `versionName` in Gradle and the manifest consistently.
2. Run the JVM tests, build, verify application metadata and inspect the APK signature.
3. Validate on an actual supported cable, including read-only, reversible test, apply, recovery and reconnect checks.
4. Prepare release notes and checksums.
5. Sign with a secure maintainer-owned release key; never commit the signing store or password. Use Android Studio's Generate Signed Bundle/APK or a controlled signing environment. Publish only verified artifacts, e.g. in a GitHub release.

Package ID: `com.bk.ew300dac`. Min SDK 26; target 34; compile 35. Release signing material is not distributed. Independent builds cannot update existing installs signed with a different certificate. To switch signatures, restore original tuning, export profiles and backups where possible, and only then uninstall.
