# SmartHomeHouse mobile documentation

This is the entry point for the Android app documentation. The Android app is a
separate portrait app for the default house; desktop behavior is unchanged.

## Current status

- Package `com.stormlu.smarthomehouse`, mobile version `1.0.0` / version code `10000`.
- The Android release version is independent from the desktop `1.1.1` version.
- Compile/target SDK 36, minSdk 28, arm64-v8a release build, portrait only.
- Clean install starts with the default 14-device house (`9 / 14` on).
- Desktop rebuilt and the existing tests passed 4/4.
- The API 36 x86_64 host-GPU emulator passed startup, navigation, add/edit/delete,
  validation, save/load, empty-state, bulk-action, undo and lifecycle checks.
- The final arm64-v8a release APK was built, aligned and debug-keystore signed.
- **No physical phone was available.** Emulator results are recorded as `[~] BUILT ONLY`,
  not as phone verification.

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
| [ANDROID_BUILD.md](ANDROID_BUILD.md) | Toolchain, build commands, signing, install and clean-install checks |
| [PARITY_CHECKLIST.md](PARITY_CHECKLIST.md) | Current desktop-to-mobile feature checklist and verification marks |
| [screenshots/step4/](screenshots/step4/) | Selected startup, replay, adaptive-size and reduced-motion evidence |

## Verification labels

- `[~] BUILT ONLY`: implemented and built; runtime checks may have been done on the
  emulator, but not on a physical phone.
- `[x] VERIFIED ON PHONE`: only for behavior actually exercised on a phone. None are
  currently marked this way.
- `[ ]`: not implemented or not checked.

## Remaining hardware checks

These still need a physical Android phone:

- audible startup cues and sound loops, including loop silence/timing when backgrounded;
- real cutouts and system-bar safe areas, real keyboard behavior and phone frame rate;
- true two-finger pinch/pan and the curtain drag gesture;
- door-lock 0.9 s hold, OEM launcher icon and system splash behavior;
- release-keystore signing for store distribution. The current APK uses the Android
  debug keystore and is for testing only.

## Document maintenance

- Update `PARITY_CHECKLIST.md` when a feature's verification status changes.
- Keep build/signing commands and release status in `ANDROID_BUILD.md`.
- Keep this file limited to current status, the document map and hardware follow-ups.
