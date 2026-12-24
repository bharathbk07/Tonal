# Privacy policy

Tonal is an offline Android hardware-control application. The manifest requests USB host support but declares no internet, recording, location, account or analytics permission. The app has no telemetry, cloud sync or advertising integrations.

The app may read USB identity (including serial when available), firmware, gain, control flags and PEQ register values after Android grants access. These are used for compatibility checks and safe write verification. Original/pending backups, remembered verification state, settings and saved profiles are kept in local application preferences. Android backup is disabled in the manifest. Exports and copies are initiated by the user and may become visible to the system clipboard or other chosen apps; do not publicly share device identifiers or personal profile names.

Clearing application data or uninstalling removes local settings and backups but does not guarantee restoration of the cable's EQ. Restore original tuning and export needed profiles before deleting data. No developer account or server is required to use the app.

This describes Tonal v0.5, not Android or GitHub's independent policies.
