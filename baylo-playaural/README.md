# BAYLO PlayAural build validation

The pinned upstream project remains untouched in Git. The build script applies the BAYLO name, a white palette and a separate package ID to its real mobile client on the runner. The default endpoint is intentionally non-routable until a BAYLO test server exists. Original UI layout and game protocol are retained. Turkish localization and server-side age-appropriate game allowlist remain pending.

The public GitHub workflow checks Python server tests and builds a debug Android APK locally on the runner. No artifact upload or public release is enabled yet. The script substitutes generated silent audio for unverified upstream mobile audio; sound effects will not work normally. The upstream GPL-3.0-or-later and third-party notices must be preserved and all applicable distribution rights reviewed before release. No Expo/EAS account, paid service, deployment, or credential is required by this workflow.

Server CI is temporary and not a live multiplayer service. A separate authorized hosting environment, secure WSS, LiveKit, account configuration, and moderation policy are required to connect real users. Gambling-style games must be disabled for the target audience before public testing.
