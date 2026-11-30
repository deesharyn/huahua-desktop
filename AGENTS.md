# Project workflow

- Keep this a small Swift + AppKit macOS app built with swiftc and Command Line Tools.
- Do not introduce Xcode projects, xcodebuild, servers, analytics, or keyboard-content capture.
- Keep Huahua the default pet; custom pet support currently means the documented pack-loading interface, not a user-facing importer.
- Code, scripts and documentation use MIT. Artwork is separately CC BY 4.0 to the extent of maintainer-held rights; follow ASSETS_LICENSE.md and preserve attribution.
- After each independent feature or fix, run the relevant checks and create a focused, clearly described Git commit. Never commit unrelated user changes.
- Standing user authorization: after each tested feature/fix/update commit, automatically push the committed changes to the configured GitHub remote and verify the remote commit SHA. Do not ask again for routine uploads. Sync any pending project commits as part of the update; never include unrelated changes or bypass a failed audit. If the network/authentication prevents syncing, report the unsynced commits explicitly. This does not automatically create tags or binary Releases.
- Before any push, run `python3 scripts/audit-public.py` and inspect `git diff --cached` and new history. Do not publish raw photographs, personal paths, credentials, signing keys, or local test reports.
- Use a public GitHub noreply email for commits. Never force-push main or overwrite an existing release without explicit authorization.
- Publish a release only from a clean, tested commit. Keep VERSION, tag and packaged Info.plist aligned. Always state ad-hoc signing and no notarization.
