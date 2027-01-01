# Step 1 report — Android foundation

Date: 2027-01-01
Owner: DeepSeek (this step)
Scope: `mobile-docs/STEP1_deepseek_foundation.md`

## Review status

Step 1 is implemented and ready for review. The Android target, mobile entry point, shared
resources and default-house 3D scene are in place. One required check could not be performed:
no physical phone was connected, so **there is no `VERIFIED ON PHONE` result and no measured
phone frame rate**. The arm64 release APK is `BUILT ONLY`. Runtime checks below were done on a
host-GPU Android 16 (API 36) emulator, matching the project's SDK 36 requirement and
Qt 6.11.2's documented platform range.

## Result

| Item | Result | Evidence |
| --- | --- | --- |
| Desktop still builds, launches and passes tests | VERIFIED ON HOST | CMake build exit 0; CTest 4/4; desktop exe stayed alive with title `SmartHomeHouse` for 8 s and no stderr/QML errors. |
| Separate Android target in the repo CMake | BUILT ONLY / RUNTIME-TESTED ON EMULATOR | `SmartHomeMobile` builds from the shared root; no separate project. |
| arm64-v8a release APK | BUILT ONLY | `assembleRelease` exit 0 after the Android exit guard was added; package metadata, ABI and v3 signature checked. Not installed on a phone. |
| Portrait full-screen mobile shell | VERIFIED ON EMULATOR | API 36 (Android 16), 1080×2400, host GPU; safe-area padding and full-bleed background. |
| Default house rendered with original look | VERIFIED ON EMULATOR | Correct beige/wood/green palette, walls, furniture, room lights and decorative objects visible. |
| Scene packaged entirely in the APK | VERIFIED ON EMULATOR | Emulator had no project/Qt development files; all QML imports and resources came from the APK. |
| Bundled fonts and Chinese device badge | VERIFIED ON EMULATOR | Logcat reports all four family faces loaded; screenshot shows `14 台设备`. |
| One-finger orbit and tap picking | PARTIALLY VERIFIED ON EMULATOR | Swipe rotated the house in screenshot; `pick(x, y)` is wired to `roomPicked`/`devicePicked`, but there is no visible consumer in Step 1, so tap events were not visually asserted. |
| Phone frame rate | NOT VERIFIED | No phone connected. No FPS number is claimed. |
| Phone Back-key behavior (Android 16 rule) | VERIFIED ON EMULATOR (API 36), NOT VERIFIED ON PHONE | Add-to-close is empty in Step 1, so Back returns to the launcher. With the Qt-documented Android guard in `mobile/main.cpp`, no native crash appears, the process is reaped and relaunch renders correctly. The manifest keeps `enableOnBackInvokedCallback="false"`. |
| Mobile-specific quality reduction | NOT APPLIED | Only justified after phone measurement; AA/AO/shadows remain as designed. |

![Step 1 mobile scene on the API 36 host-GPU emulator](../out/build/step1-api36-final.png)

## What is included

- `mobile/main.cpp` loads `MobileMain.qml` directly from the `SmartHomeHouse` QML module. It exposes
  the same context names as desktop (`homeBackend`, `soundManager`, `skySettings`) and installs the
  bundled fonts. It does not compile the desktop window, splash controller, house library or editor.
- `mobile/main.cpp` also sets `QT_ANDROID_NO_EXIT_CALL=1` before constructing `QGuiApplication`, on
  Android only. API 36 testing exposed a `libhwui` abort (`FORTIFY: pthread_mutex_lock called on a
  destroyed mutex`) after Back finished the Activity. This is Qt's documented workaround: Android
  reaps the process instead of Qt's native `exit()`, so global destructors are skipped during
  teardown. The desktop entry point and shared code are untouched.
- `mobile/qml/MobileMain.qml` is the full-screen portrait shell. It respects `SafeArea` and shows a
  small live badge with the actual backend device count (`14 台设备`).
- `mobile/qml/scene/HouseScene3D.qml` is a mobile copy of the desktop default house. It uses the
  same `house.js` geometry, materials, room labels, window/door details, live device lights, AC
  halos, curtains, lock indicator and grow-in animation. The camera starts at yaw 90° and computes
  its distance from the viewport aspect ratio so the default house fits a portrait width.
- The scene exposes the Step 2 interface from the task: `yaw`, `pitch`, `distance`, `nightMode`,
  `fullWalls`, `pick(x, y)`, `focusRoom(name)`, `roomPicked` and `devicePicked`.
- `mobile/mobile.cmake` defines `SmartHomeMobile`, packages the shared theme/common controls/device
  cards, shared audio and sky C++ types, sky QML effects, fonts, icons, sounds and the mobile QML.
  Main QML file is `MobileMain.qml`; module URI is `SmartHomeHouse` 1.0.
- `mobile/android/AndroidManifest.xml` sets package `com.stormlu.smarthomehouse`, version
  `1.1.1` / `10101`, portrait orientation, compile/target SDK 36, min SDK 28 and
  `android:enableOnBackInvokedCallback="false"`.

Startup animation, control surfaces, multi-touch gestures, persistence wiring and the rest of
the mobile UI are deliberately left for Step 2 onward.

## Shared/desktop impact

Only `CMakeLists.txt` changed outside `mobile/` and `mobile-docs/`. Shared QML/resource lists were
lifted to one location; the desktop executable, its sources, its resources and its tests are kept
in the non-Android branch of the same CMake directory. `qml/Main.qml`, `qml/`, `core/`,
`controllers/`, `infrastructure/` and `app/` were not modified.

No new third-party dependency was added. Android uses the same Qt modules and existing Qt
Quick 3D sky effects/resources.

## Verification details

- Desktop tests: `tst_smarthome`, `tst_layout`, `tst_sky`, `tst_audio` — all passed after the final
  Android-only change.
- Desktop smoke run: process alive after 8 s, title `SmartHomeHouse`, no error text in redirected
  output; process was then stopped by this session.
- Emulator runtime log: `out/build/step1-api36-logcat.txt`; no `QQml`, QML or fatal errors.
  All four bundled font faces were loaded.
- Emulator orbit gesture: `adb -s emulator-5554 shell input touchscreen swipe 540 1300 840 1300 700`,
  followed by `out/build/step1-api36-orbit.png`; the house orientation changed.
- Back and relaunch on API 36: `input keyevent KEYCODE_BACK` returned to the launcher, the app
  process disappeared, `logcat -b crash` was empty and no `Fatal signal` or `FORTIFY` appeared.
  Relaunching started a new process and rendered the scene again
  (`out/build/step1-api36-after-back.png`, `out/build/step1-api36-relaunch.png`). Before the guard,
  the same test reproduced the `FORTIFY` SIGABRT twice
  (`out/build/step1-api36-back-crash.txt`).
- Release artifact: `out/build/artifacts/SmartHomeMobile-step1-arm64-release.apk` (SHA-256
  `86D5336A5A5C582CEF90FD8BBF92B12F4020CA3513E62AA6367F4686CD77386D`); package metadata checked
  with `aapt2 dump badging`; v3 signature verified with `apksigner`; aligned with `zipalign`. It is
  signed with the local Android debug keystore (not a production release key).

## Environment findings for the next step

- **JDK:** installed JDK is 25 LTS at `D:\JavaSDK\SDK25`, not 21 as expected in `AGENTS.md`.
  Qt 6.11.2 Android arm64 and x86_64 builds completed successfully with it. No JDK change was made.
- **Path with spaces:** Qt 6.11.2 `androiddeployqt` cannot deploy QML imports from the real
  workspace path because it contains spaces. A junction `D:\SmartHomeHouse-step1-src` already
  points to this workspace and was used for all Android builds. The Android build scripts and
  handoff contain the exact commands.
- **Emulator:** the verification baseline is `Medium_Phone_API_36` (Google APIs x86_64,
  Android 16/API 36, 1080×2400, 420 dpi), started with `-gpu host`. Dismiss Android's first-run
  “Viewing full screen” education overlay once with “Got it” before capturing the app; it dims the
  scene on first launch. An earlier API 37 run is outside Qt 6.11.2's documented support and is
  superseded. In that earlier run, `-gpu swiftshader_indirect` was extremely slow (tens of seconds
  for the first 3D frame) and produced a flat lime-green frame; use `-gpu host` for screenshots.
- **Warnings:** the build prints non-fatal import-scanner warnings for optional QtQuick Controls
  desktop styles and optional host CMake packages. They do not appear as runtime QML errors.
- **Documentation:** the final `Prompt/finalstructure/ARCHITECTURE.md` was available and checked at
  the end of this step. Step 1 follows its separate mobile target and dependency rules; files
  listed there for later stages were not created early.

Exact build, signing, install and emulator commands are in `mobile-docs/HANDOFF.md`.

## Handoff to Step 2 (Gemini)

1. Build the gesture layer in the mobile QML: one-finger orbit, two-finger pinch/pan and
   double-tap focus, using the existing `HouseScene3D` API and `pick(x, y)`. Address the framing
   limitation exposed in Step 1: the fixed camera distance fits only the default yaw/pitch, so a
   large yaw drag lets the rotated footprint extend past the portrait edges. Refit or clamp the
   camera during gestures.
2. Add mobile control surfaces under `mobile/qml/`, using shared theme tokens and controls.
   Do not modify desktop `qml/Main.qml`; replace the debug badge when the real HUD arrives.
3. Keep any Android-specific visual changes inside the mobile scene copy. Do not alter the shared
   desktop look. With no phone frame data, do not reduce AA/AO/shadow blindly.
4. When a phone is available, install the arm64 release APK, measure frame rate and test Android 16
   Back/safe-area behavior, including that the Android no-exit guard prevents the `libhwui` abort
   while Back still returns to the launcher and the app relaunches. Update the labels from
   `NOT VERIFIED` / `BUILT ONLY` only with evidence.
5. Append the Step 2 section to `mobile-docs/HANDOFF.md`.

## Ready for review

The build outputs and API 36 screenshots are under `out/build/`. The API 36 emulator is left open
with the app in the foreground for inspection. This session did not commit, reset or push
anything. The next step is intentionally not started; it is waiting for the user's review.
