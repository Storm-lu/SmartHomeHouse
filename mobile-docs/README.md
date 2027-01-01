# SmartHomeHouse mobile documentation

This is the entry point for the Android app documentation. Steps 1–5 are complete.
The Android app is a separate portrait app for the default house; desktop behavior is
unchanged.

## Current status

- Package `com.stormlu.smarthomehouse`, version `1.1.1` / version code `10101`.
- Compile/target SDK 36, arm64-v8a release build, portrait only.
- Clean install starts with the default 14-device house (`9 / 14` on).
- Desktop rebuilt and the existing tests passed 4/4 after the last shared-code change.
- The API 36 x86_64 host-GPU emulator passed startup, navigation, add/edit/delete,
  validation, save/load, empty-state, bulk-action, undo and lifecycle checks.
- The final arm64-v8a release APK was built, aligned and debug-keystore signed.
- **No physical phone was available.** Emulator results are recorded as `[~] BUILT ONLY`,
  not as phone verification.

The final generated APK is local to this checkout and is not committed:

```text
out\build\artifacts\SmartHomeMobile-step5-arm64-release.apk
SHA-256 65A6780DC1E71CC76B05768DDAD6FF597B092D2E653F686A01E9F7434E6981CD
```

Rebuild and signing instructions are in [ANDROID_BUILD.md](ANDROID_BUILD.md).

## Start here

| Document | Use it for |
| --- | --- |
| [ANDROID_BUILD.md](ANDROID_BUILD.md) | Toolchain, build commands, signing, install and clean-install checks |
| [PARITY_CHECKLIST.md](PARITY_CHECKLIST.md) | Current desktop-to-mobile feature checklist and verification marks |
| [HANDOFF.md](HANDOFF.md) | Append-only implementation history, evidence, limitations and agent conventions |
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
- release-keystore signing for distribution. The current APK uses the Android debug
  keystore and is for testing only.

## Task briefs and history

The task files below are the original step briefs, kept as history:

- [STEP1_deepseek_foundation.md](STEP1_deepseek_foundation.md)
- [STEP1_REPORT.md](STEP1_REPORT.md)
- [STEP2_gemini_shell.md](STEP2_gemini_shell.md)
- [STEP3_deepseek_features.md](STEP3_deepseek_features.md)
- [STEP4_gemini_splash_polish.md](STEP4_gemini_splash_polish.md)
- [STEP5_deepseek_qa.md](STEP5_deepseek_qa.md)

`HANDOFF.md` is append-only: each section describes the state at the end of its step.
Later steps supersede earlier pending notes. For example, the Step-3 replay hook is
connected in Step 4, and the Step-2 “awaiting approval” note is historical only.

## Document maintenance

- Update `PARITY_CHECKLIST.md` when a feature's verification status changes.
- Append new step records to `HANDOFF.md`; do not rewrite earlier step history.
- Keep build/signing commands and release status in `ANDROID_BUILD.md`.
- Keep this file limited to current status, the document map and hardware follow-ups.
