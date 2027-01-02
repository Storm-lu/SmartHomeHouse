# SmartHomeHouse mobile documentation

This is the entry point for the Android app documentation. The Android app is a
separate portrait app for the default house; desktop behavior is unchanged.

Project-wide documentation is in Chinese: [root README](../README.md) (downloads,
versions and Windows/Android build commands), [architecture](../docs/architecture.md),
[API reference](../docs/api.md), [user manual](../docs/user_manual.md) and
[project structure](../docs/project_structure.md). The pages below focus on Android
build, verification and parity details.

## Current status

- Package `com.stormlu.smarthomehouse`, mobile version `1.0.0` / version code `10000`.
- The Android release version is independent from the desktop `1.1.1` version.
- Compile/target SDK 36, minSdk 28, arm64-v8a release build, portrait only.
- Clean install starts with the default 14-device house (`9 / 14` on).
- Desktop rebuilt and the existing tests passed 4/4.
- The API 36 x86_64 host-GPU emulator passed startup, navigation, add/edit/delete,
  validation, save/load, empty-state, bulk-action, undo and lifecycle checks.
- The final arm64-v8a release APK was built, aligned and debug-keystore signed.
- On 2027-01-02 the same APK was clean-installed and exercised on a HONOR DNN-AN00
  (Android 17 / API 37, arm64, 361 dp wide). Agent-observed checks are marked
  `[x] VERIFIED ON PHONE` in `PARITY_CHECKLIST.md`; the phone owner also reported the
  remaining manual sound / gesture checks passing.
- On 2027-01-02 the owner also reported completing all remaining verification on another
  phone with no problems. All implemented checklist items are now `[x] VERIFIED ON PHONE`
  in `PARITY_CHECKLIST.md`, with per-item provenance (agent-observed vs user-reported).

The final generated APK is local to this checkout and is not committed. It is also
attached to the GitHub [mobile-v1.0.0 release](https://github.com/Storm-lu/SmartHomeHouse/releases/tag/mobile-v1.0.0):

```text
out\build\artifacts\SmartHomeMobile-v1.0.0-arm64-release.apk
SHA-256 BDC84CE91E808145C74B582FD55BB239368215266125B18113A8E0A58E33839F
```

Rebuild and signing instructions are in [ANDROID_BUILD.md](ANDROID_BUILD.md).

## Start here

| Document | Use it for |
| --- | --- |
| [Root README](../README.md) | Downloads, SHA-256 checksums, desktop and mobile versions, build entry points |
| [User manual: Android section](../docs/user_manual.md) | Installing and using the Android app, feature scope and verification status |
| [Architecture](../docs/architecture.md) | Shared layers and the Android single-window startup architecture |
| [API reference](../docs/api.md) | Android context properties, startup controller and shared services |
| [Project structure](../docs/project_structure.md) | Source layout, ownership boundaries and maintenance rules |
| [ANDROID_BUILD.md](ANDROID_BUILD.md) | Toolchain, build commands, signing, install and clean-install checks |
| [PARITY_CHECKLIST.md](PARITY_CHECKLIST.md) | Current desktop-to-mobile feature checklist and verification marks |
| [screenshots/step4/](screenshots/step4/) | Selected startup, replay, adaptive-size and reduced-motion evidence |

## Verification labels

- `[~] BUILT ONLY`: implemented and built; runtime checks may have been done on the
  emulator, but not on a physical phone.
- `[x] VERIFIED ON PHONE`: behavior exercised on a physical phone; see
  `PARITY_CHECKLIST.md` for per-item provenance (agent-observed on the HONOR DNN-AN00, or
  user-reported on a second phone).
- `[ ]`: not implemented or not checked.

## Verification notes

- All implemented items in `PARITY_CHECKLIST.md` are `[x] VERIFIED ON PHONE`.
- Agent-observed evidence comes from a HONOR DNN-AN00 (Android 17 / API 37, arm64, 361 dp
  wide). The owner then completed all remaining checks on a second phone and reported no
  problems; that phone's model and Android version were not recorded, and those items are
  marked user-reported.
- The APK remains Android-debug-keystore signed for course demo/testing, not store
  distribution.
- Earlier HONOR-only observations (early system bars during the splash on Android 17, the
  adb tap anomaly after 全屋关, the SensorCard `sparklinePoints` binding-loop warning and
  the 361 dp subtitle elision) remain in `HANDOFF.md` as history. This documentation update
  changed no code and does not claim they were fixed.

## Document maintenance

- Update `PARITY_CHECKLIST.md` when a feature's verification status changes.
- Keep build/signing commands and release status in `ANDROID_BUILD.md`.
- On a version or artifact change, keep `mobile/mobile.cmake`, the root
  [README](../README.md) download/checksum section, this status section and
  `ANDROID_BUILD.md` artifact/path records in sync, and update the version and checksum
  in the [Android user manual section](../docs/user_manual.md). The desktop and Android
  versions are independent.
- Update the [user manual](../docs/user_manual.md) when the visible Android feature set
  or behavior changes; keep emulator evidence marked `[~] BUILT ONLY` until exercised on
  a physical phone.
- Keep this file limited to current status, the document map and hardware follow-ups.
