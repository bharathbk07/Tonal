# Security policy

## Supported versions

Current experimental source versions are Android v0.5 and macOS v0.9.4. No earlier version is actively maintained. This is a hobby audio and hardware companion with no guaranteed support or remediation timeline.

## Reporting

Use GitHub's private vulnerability reporting under **Security → Report a vulnerability**, when enabled. If it is unavailable, open a minimal issue asking the maintainer for a private reporting channel; do not include exploitation details, identifiers or private backups in the public issue.

Describe the affected platform, version, device and firmware, expected and observed behavior, reproducible steps and any relevant redacted logs. Flag unsafe USB writes, unexpectedly elevated gain, bypassed guards, failed restoration or exposure of USB identifiers as safety-sensitive issues. Pause playback, remove the IEMs and discontinue affected operation if there is an unsafe result.

The M2 speaker backend rejects unsupported audio formats and devices with physical input streams, and returns to native on detected transport faults; these checks do not constitute a hearing-protection system. Stop EQ if the audio unexpectedly changes, disconnects or distorts. Never send credentials, signing keys, private backups, USB serial numbers or live exploit instructions in a public report. Please allow time to assess and remediate before public disclosure.
