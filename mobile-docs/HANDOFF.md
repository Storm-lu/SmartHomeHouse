# SmartHomeHouse mobile handoff

This file is append-only. Each step adds its own section below. The sections are a
historical record of the state at the end of each step; later steps supersede earlier
pending notes.

## Current status at a glance (end of Step 5)

- All five mobile steps are complete. Read [README.md](README.md) for the document map,
  [ANDROID_BUILD.md](ANDROID_BUILD.md) for build/release instructions and
  [PARITY_CHECKLIST.md](PARITY_CHECKLIST.md) for the current feature checklist.
- Final generated release artifact (not committed):
  `out\build\artifacts\SmartHomeMobile-step5-arm64-release.apk`, 130,593,056 bytes,
  SHA-256 `65A6780DC1E71CC76B05768DDAD6FF597B092D2E653F686A01E9F7434E6981CD`.
- Final builds passed: desktop rebuild + existing tests 4/4, x86_64 debug APK, and
  arm64-v8a release APK (aligned and debug-keystore signed, v3 verified).
- Runtime checks were on the API 36 x86_64 host-GPU emulator. **Nothing is verified on a
  physical phone**, so all checklist items remain `[~] BUILT ONLY`.
- Current follow-ups are hardware-only: audible cues/loop silence, real cutouts/IME,
  true multi-touch, phone FPS, door-lock hold and curtain drag, OEM launcher behavior and
  distribution signing. There is no known open functional bug in the documented flows.
- Corrections to Step-4 file inventory: the Android resources actually added are
  `mobile/android/res/drawable/splash_background.xml`, `values/colors.xml`,
  `values/styles.xml`, `values-v31/styles.xml`, `mipmap-anydpi-v26/ic_launcher*.xml` and
  the launcher PNGs under `mipmap-*`. There are no `drawable/splash_icon.xml` or
  `drawable/ic_launcher_foreground.xml` files.

## Step 1 - DeepSeek - 2027-01-01

Done:
- Split the root CMake entry point into shared code, a desktop branch and an Android branch. `smarthome_core`, shared QML source lists and resource aliases remain shared. The Android branch is included with `include(mobile/mobile.cmake)`, not `add_subdirectory`.
- Added the Android target `SmartHomeMobile` with QML module URI `SmartHomeHouse`, version `1.0`. It packages the shared theme, common controls, device cards, audio/sky C++ sources, sky effects, `house.js`, fonts, icons and sounds. Package `com.stormlu.smarthomehouse`, version `1.1.1` / version code `10101`, compile SDK `36`, target SDK `36`, portrait-only manifest.
- Added the mobile entry point with the same QML context names as desktop (`homeBackend`, `soundManager`, `skySettings`). It installs the existing bundled fonts and does not compile the desktop window, splash, house library or editor.
- Copied the default-house 3D scene into `mobile/qml/scene/HouseScene3D.qml`, with walls, furniture, doors, windows, live room lights, AC halos, curtains, door-lock indicator, grow-in animation, safe-floor picking and the Step 2 public interface (`yaw`, `pitch`, `distance`, `nightMode`, `fullWalls`, `pick(x, y)`, `focusRoom(name)`, `roomPicked`, `devicePicked`). Default camera yaw is 90 degrees and distance is computed from the viewport aspect ratio and house footprint.
- Added full-screen `MobileMain.qml` with safe-area-aware debug badge showing the live `homeBackend` device count.
- Fixed the runtime-required `import QtQuick3D.Helpers` in the mobile scene for `ExtendedSceneEnvironment`.
- Verified desktop build, smoke launch and tests; verified the x86_64 debug APK on a host-GPU Android 16 (API 36) emulator; rebuilt and debug-signed the arm64 release APK after adding the Android exit guard.
- Fixed a reproduced API 36 Back-exit abort: after Back finished the Activity, `libhwui` reported `FORTIFY: pthread_mutex_lock called on a destroyed mutex` and the process died with SIGABRT. `mobile/main.cpp` now sets Qt's documented `QT_ANDROID_NO_EXIT_CALL=1` on Android before app construction. With the guard, Back returns to the launcher with an empty crash buffer, and relaunch renders the scene again.

Files added:
- `mobile/main.cpp`
- `mobile/mobile.cmake`
- `mobile/qml/MobileMain.qml`
- `mobile/qml/scene/HouseScene3D.qml`
- `mobile/android/AndroidManifest.xml`
- `mobile-docs/STEP1_REPORT.md`
- `mobile-docs/HANDOFF.md`

Files changed (mark shared/desktop files with *):
- `CMakeLists.txt` * - shared/desktop/Android split only; desktop target and behavior retained.
- `mobile/main.cpp` - added the Android-only `QT_ANDROID_NO_EXIT_CALL=1` guard to prevent the native `libhwui` abort during Activity exit. No desktop or shared file was changed for this follow-up.

No changes were made to `core/`, `controllers/`, `infrastructure/`, `app/`, or `qml/`. `qml/Main.qml` was not edited.

How to build and run:
- This host has a space in the project path. Qt 6.11.2's `androiddeployqt` fails to deploy QML imports from that path. A directory junction already exists at `D:\SmartHomeHouse-step1-src`, pointing to `D:\Qt Project\SmartHomeHouse\SmartHomeHouse`. Use that junction for all Android configure/build commands. Do not use the `x64-*` presets for Android.
- Toolchain checked: Qt `6.11.2`, JDK `25` LTS at `D:\JavaSDK\SDK25`, Android SDK `D:\Android\SDK` with API 36, NDK `27.2.12479018`, Ninja `D:\Qt\Tools\Ninja\ninja.exe`. The host JDK is 25, not 21; the Android build and Gradle 9.3.1 succeeded with it.
- Android arm64 release configure/build (run from a `cmd.exe` prompt):

```
call "D:\Vs\Products\Common7\Tools\VsDevCmd.bat" -arch=x64 -host_arch=x64
set "JAVA_HOME=D:\JavaSDK\SDK25"
set "ANDROID_SDK_ROOT=D:\Android\SDK"
set "ANDROID_HOME=D:\Android\SDK"
set "ANDROID_NDK_ROOT=D:\Android\SDK\ndk\27.2.12479018"
set "PATH=D:\Qt\6.11.2\android_arm64_v8a\bin;D:\Qt\6.11.2\mingw_64\bin;%PATH%"
"D:\Qt\6.11.2\android_arm64_v8a\bin\qt-cmake.bat" -S "D:\SmartHomeHouse-step1-src" -B "D:\SmartHomeHouse-step1-src\out\build\step1-android-short" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_MAKE_PROGRAM="D:/Qt/Tools/Ninja/ninja.exe" -DANDROID_SDK_ROOT=D:/Android/SDK -DANDROID_NDK_ROOT=D:/Android/SDK/ndk/27.2.12479018 -DQT_ANDROID_ABIS=arm64-v8a
"D:\Qt\Tools\CMake_64\bin\cmake.exe" --build "D:\SmartHomeHouse-step1-src\out\build\step1-android-short" --parallel
```

- The Gradle output at `out\build\step1-android-short\android-build\build\outputs\apk\release\android-build-release-unsigned.apk` and the copied `SmartHomeMobile.apk` are unsigned before the explicit signing step. The final installable arm64 artifact was aligned and signed with the local Android debug keystore:

```
D:\Android\SDK\build-tools\36.0.0\zipalign.exe -f -p 4 out\build\step1-android-short\android-build\SmartHomeMobile.apk out\build\artifacts\SmartHomeMobile-step1-arm64-release-aligned.apk
D:\Android\SDK\build-tools\36.0.0\apksigner.bat sign --ks "%USERPROFILE%\.android\debug.keystore" --ks-key-alias androiddebugkey --ks-pass pass:android --key-pass pass:android --out out\build\artifacts\SmartHomeMobile-step1-arm64-release.apk out\build\artifacts\SmartHomeMobile-step1-arm64-release-aligned.apk
```

- Final arm64 release APK: `out\build\artifacts\SmartHomeMobile-step1-arm64-release.apk` (SHA-256 `86D5336A5A5C582CEF90FD8BBF92B12F4020CA3513E62AA6367F4686CD77386D`, debug-signed, v3 scheme verified). It includes the Android exit guard.
- Install and launch on a connected arm64 phone:

```
D:\Android\SDK\platform-tools\adb.exe install -r out\build\artifacts\SmartHomeMobile-step1-arm64-release.apk
D:\Android\SDK\platform-tools\adb.exe shell am start -W -n com.stormlu.smarthomehouse/org.qtproject.qt.android.bindings.QtActivity
```

- Android x86_64 debug build used for emulator runtime testing (reruns configure and builds):

```
call out\build\step1-build-android-x86.cmd
D:\Android\SDK\platform-tools\adb.exe -e install -r out\build\step1-android-x86-debug-short\android-build\SmartHomeMobile.apk
D:\Android\SDK\platform-tools\adb.exe -e shell am start -W -n com.stormlu.smarthomehouse/org.qtproject.qt.android.bindings.QtActivity
```

- Primary emulator used for verification: `Medium_Phone_API_36` (Google APIs x86_64, Android 16/API 36, 1080×2400, 420 dpi), started with `-gpu host`:

```
D:\Android\SDK\emulator\emulator.exe -avd Medium_Phone_API_36 -no-snapshot -no-audio -no-boot-anim -gpu host -no-metrics
```

- Dismiss the one-time Android “Viewing full screen” education overlay (“Got it”) on first launch. The earlier `Medium_Phone_API_37.0` AVD is outside Qt 6.11.2's documented support and is superseded.

- Desktop build and tests used the existing test-enabled directory `out\build\step1-desktop`:

```
call "D:\Vs\Products\Common7\Tools\VsDevCmd.bat" -arch=x64 -host_arch=x64
set "PATH=D:\Qt\6.11.2\msvc2022_64\bin;%PATH%"
"D:\Qt\Tools\CMake_64\bin\cmake.exe" --build out\build\step1-desktop --parallel
"D:\Qt\Tools\CMake_64\bin\ctest.exe" --test-dir out\build\step1-desktop --output-on-failure
out\build\step1-desktop\SmartHomeHouse.exe
```

VERIFIED ON PHONE:
- None. No physical phone was connected (`adb devices` listed only `emulator-5554`).

BUILT ONLY / NOT VERIFIED:
- Desktop: build succeeded; `ctest` passed 4/4 test executables (`tst_smarthome`, `tst_layout`, `tst_sky`, `tst_audio`); existing desktop exe smoke-launched, stayed alive and exposed window title `SmartHomeHouse` for 8 seconds with no stderr/QML errors.
- arm64-v8a release APK: `BUILT ONLY`. Gradle `assembleRelease` succeeded after the exit guard was added; package/ABI/SDK metadata checked; `zipalign` and `apksigner verify` succeeded. It has not been installed or run on an arm64 phone or arm64 emulator.
- x86_64 debug APK: runtime-verified on an Android 16 (API 36) host-GPU emulator (not a phone): default 3D house renders with correct colors, top-left badge reads `14 台设备`, bundled fonts loaded in logcat, no `QQml`/QML/Fatal errors in logcat, and one-finger orbit swipe rotated the scene. Back returns to the launcher with an empty crash buffer, and relaunch renders correctly. Screenshots: `out\build\step1-api36-final.png`, `out\build\step1-api36-orbit.png`, `out\build\step1-api36-after-back.png`, `out\build\step1-api36-relaunch.png`.
- Phone frame rate: `NOT VERIFIED`. No phone was available, so no FPS claim is made and no antialiasing/AO/shadow values were changed.
- Android 16 Back behavior on a real phone: `NOT VERIFIED`; the API 36 emulator result above is not a phone result. Manifest has `android:enableOnBackInvokedCallback="false"`.
- Performance-related quality reduction: not applied (no measurements to justify it).

Known bugs and unfinished work:
- No physical-phone testing or FPS measurement yet. On the next phone run, capture frame timing with Qt Creator's QML Profiler or an on-device frame counter; only if needed reduce MSAA, AO or shadow quality in the mobile scene copy, and record each change.
- Step 1 camera framing fits the default yaw/pitch only. After a large one-finger yaw drag, the rotated house can extend past the portrait edges. The Step 2 gesture layer should refit or clamp the camera; this was not changed for the API 36 switch.
- API 36's first launch shows Android's “Viewing full screen / Got it” education overlay, which dims the scene until dismissed. It is a one-time system overlay, not a QML error.
- An earlier run used `Medium_Phone_API_37.0`, which is outside Qt 6.11.2's officially supported Android versions and is superseded by API 36. In that earlier run, `-gpu swiftshader_indirect` was unusably slow and produced a lime-green flat frame; use `-gpu host` for emulator screenshots.
- Build still prints non-fatal QML import-scanner warnings for optional desktop control styles (`QtQuick.NativeStyle`, `QtQuick.Controls.Windows`, `QtQuick.Controls.Windows.impl`). The APK launches with no runtime QML errors. GTK host CMake also reports optional Qt6TaskTree/AssetDownloader warnings.
- The final `Prompt\finalstructure\ARCHITECTURE.md` was checked at the end of Step 1; this work follows its mobile-target separation and dependency rules. Files it lists for later stages were not created early.
- The 3D scene is intentionally a mobile copy now; shared component coverage needed by later mobile screens has not been runtime-exercised beyond what is loaded by this scene.

Conventions the next agent must follow:
- Keep `qml/`, `app/`, `core/`, `controllers/` and desktop behavior unchanged. Add mobile-specific UI under `mobile/`; `qml/Main.qml` is the desktop reference and was not edited.
- Keep `include(mobile/mobile.cmake)` in the root file so source-file alias properties stay in one CMake directory scope. Android QML uses module URI `SmartHomeHouse` version `1.0`, so existing `import SmartHomeHouse` lines work.
- Keep `import QtQuick3D.Helpers` in `HouseScene3D.qml`; without it `ExtendedSceneEnvironment` is unavailable at runtime even though compilation may pass.
- Use `D:\SmartHomeHouse-step1-src` for Android builds because of the space in the real source path. In batch files use `set "JAVA_HOME=..."` without trailing whitespace.
- Build BOTH desktop and Android after shared-file/CMake changes, and run CTest. Never label emulator results as phone-verified.
- Keep `QT_ANDROID_NO_EXIT_CALL=1` set before `QGuiApplication` on Android unless a replacement is re-tested on API 36 Back exit and relaunch. It prevents the reproducible `libhwui` destroyed-mutex SIGABRT; the trade-off is that global destructors are skipped during process teardown. Do not widen it to desktop.
- Android verification baseline is API 36 / SDK 36. Do not quote the earlier API 37 runtime checks as current evidence.
- Step 2 owns orbit/pinch/pan/double-tap gestures and mobile control surfaces; Step 1 only provides one-finger rotate, tap picking and the scene API listed above.
- Keep all user-facing strings in Simplified Chinese copied from the desktop source, and keep touch targets at least 48 dp with no hover dependency.
- Append the next step below this section; do not overwrite this history.


## Step 2 - Gemini - 2027-01-01

Done:
- **M1 (approved on API 36 emulator)**: Built the portrait mobile shell matching the desktop design tokens (`Theme`, `Icons`, `SvgIcon`, `GlassSurface`, `CockpitButton`):
  - Three-detent `BottomSheet.qml` (`collapsed` / `half` / `full`) dragged by handle/header only, velocity-aware snapping, touch blocker preventing leaks to the 3D/2D house.
  - Four-tab `BottomNavBar.qml` (`设备` / `场景` / `日志` / `设置`) respecting bottom `SafeArea`.
  - Single horizontal scrolling `RoomChipRow.qml` built from `homeBackend.rooms` (runtime-added rooms filter only).
  - `TabPlaceholder.qml` for pending tabs.
  - Fixed Android OpenGL ES `glGenerateMipmap` (`GL error 0x502`) blank-icon issue in shared `SvgIcon.qml` via `mipmap: Qt.platform.os !== "android"`.
  - Set platform-conditional `Theme.hitTarget: Qt.platform.os === "android" ? 48 : 40` (desktop stays `40`).
- **M2 (approved on API 36 emulator)**:
  - Added `HousePlan2D.qml` (copied desktop 2D blueprint: dark dot grid, furniture, room light glow following brightness & Kelvin color temp, walls, doors/windows, selected highlight, entrance lock indicator, live sensor/AC/curtain labels) with 1-finger pan, 2-finger pinch zoom & pan, double-tap reset, tap-to-select, and sheet-aware vertical centering.
  - Added right-edge floating `ViewToolbar.qml` (`2D/3D`, `日间/夜间`, `全高墙`, all >= 48 dp, inside top/right safe areas, hidden when sheet is `full`).
  - Upgraded `HouseScene3D.qml` gestures (`DragHandler` 1-finger orbit clamped `-89..-15`, `PinchHandler` 2-finger zoom & XZ pan, `TapHandler` double-tap reset and single-tap pick that never fires after drags).
  - Fixed `framedDistanceFor(yaw, pitch, viewWidth, viewHeight, usableHeight)` to use the full `View3D` aspect ratio while fitting vertically inside the band uncovered by the bottom sheet, plus `cameraOffsetY` so the whole house rises above the `half` sheet and stays unclipped after large yaw drags (resolves Step 1 framing limitation).
  - Added shared `sceneBackdrop` in `MobileMain.qml` (`skyBackdrop` + `MeteorShowerItem` behind both 3D/2D views, `SnowfallItem` on top with passive `PointHandler` breeze that never steals gestures); `HouseScene3D.showSkyBackdrop: false` prevents duplicate meteor layers.
  - Raised mobile `BottomSheet` `GlassSurface` `tintOpacity` to `0.84` for >= 4.5:1 legibility when backdrop blur is unavailable on emulator GPUs.
- **M3 (pending user review)**:
  - Added `ToastBanner.qml` (success / error / undo, 5-second countdown bar, `撤销`, close button) floating above quick actions when expanded or above the sheet edge when collapsed.
  - Added `QuickActionsBar.qml` (current room light toggle, `全屋开`, `全屋关`, with 5-second undo snapshot & restore).
  - Added `LightReferencePage.qml` rendering **only** `Light` cards via the shared `DeviceCardFactory` inside a `Flickable` + `Column` + `Repeater` (clean pattern for Step 3).
  - Ported toast/undo, `sceneSoundFor()`, and `syncLoopStateFromBackend()` logic from desktop `ControlPanel.qml` into `MobileMain.qml` (did not edit `ControlPanel.qml`).
  - Added lifecycle pause/resume: `rootWindow.active` stops `AcFan` / `CurtainMotor` loops and pauses `MeteorShowerItem`, `SnowfallItem`, and `HouseScene3D` AC halo animations.
  - Wired Back-key priority order: expanded card/form -> sheet `full` -> `half` -> `collapsed` -> exit app (with reserved dialog/popup slot ahead of cards).
  - Fixed `BottomSheet.qml` `preferredHeight` binding loop caught in logcat by binding `toastHost`/`quickActionsHost` to `children[0].implicitHeight` instead of `childrenRect.height`.
  - Verified clean single-line layout of the M3 footer hint and inspected exact `360 dp` (`wm density 480`) layout.

Files added:
- `mobile/qml/components/BottomSheet.qml`
- `mobile/qml/components/BottomNavBar.qml`
- `mobile/qml/components/RoomChipRow.qml`
- `mobile/qml/components/ViewToolbar.qml`
- `mobile/qml/components/ToastBanner.qml`
- `mobile/qml/components/QuickActionsBar.qml`
- `mobile/qml/scene/HousePlan2D.qml`
- `mobile/qml/pages/TabPlaceholder.qml`
- `mobile/qml/pages/LightReferencePage.qml`

Files changed (mark shared/desktop files with *):
- `qml/theme/Theme.qml` * - `hitTarget: Qt.platform.os === "android" ? 48 : 40` (desktop unchanged at `40`).
- `qml/theme/SvgIcon.qml` * - `mipmap: Qt.platform.os !== "android"` (fixes Android GLES `0x502` blank icons; desktop unchanged at `true`).
- `mobile/mobile.cmake` - registered all 9 new mobile QML files and `QT_RESOURCE_ALIAS` entries.
- `mobile/qml/MobileMain.qml` - full shell, shared sky backdrop, gestures/2D/3D/toolbar wiring, toast/undo, sound cues, loop sync, lifecycle pause, Back-key priority.
- `mobile/qml/scene/HouseScene3D.qml` - multi-touch handlers, `showSkyBackdrop`, `topInset`/`coveredHeight`/`cameraOffsetY`, corrected `framedDistanceFor(...)`, `resetView()`.

No changes were made to `core/`, `controllers/`, `infrastructure/`, `app/`, `qml/Main.qml`, `qml/components/controlpanel/ControlPanel.qml`, or any device card QML.

How to build and run:
- Always build Android via the space-free junction `D:\SmartHomeHouse-step1-src` and set env vars without trailing whitespace (`set "JAVA_HOME=D:\JavaSDK\SDK25"`).
- Desktop build and tests:

```
cmd /c "call D:\Vs\Products\Common7\Tools\VsDevCmd.bat -arch=x64 -host_arch=x64 >nul && set PATH=D:\Qt\6.11.2\msvc2022_64\bin;%PATH% && D:\Qt\Tools\CMake_64\bin\cmake.exe --build out\build\step1-desktop --parallel && D:\Qt\Tools\CMake_64\bin\ctest.exe --test-dir out\build\step1-desktop --output-on-failure"
```

- Android x86_64 debug build (used on `Medium_Phone_API_36` `-gpu host` emulator):

```
cmd /c "call out\build\step1-build-android-x86.cmd"
D:\Android\SDK\platform-tools\adb.exe -e install -r "D:\SmartHomeHouse-step1-src\out\build\step1-android-x86-debug-short\android-build\build\outputs\apk\debug\android-build-debug.apk"
D:\Android\SDK\platform-tools\adb.exe -e shell am start -W -n com.stormlu.smarthomehouse/org.qtproject.qt.android.bindings.QtActivity
```

- Android arm64-v8a release build: not rebuilt in Step 2 (re-run the Step 1 arm64 configure/build + `zipalign`/`apksigner` commands before installing on a real phone).

VERIFIED ON PHONE:
- None. No physical phone was connected (`adb devices` returned empty).

BUILT ONLY / NOT VERIFIED:
- Desktop: rebuilt after `Theme.qml` and `SvgIcon.qml` edits; `ctest` passed **4/4** (`tst_smarthome`, `tst_layout`, `tst_sky`, `tst_audio`).
- Android `x86_64` debug APK: runtime-verified on `Medium_Phone_API_36` (Android 16, `-gpu host`, 1080×2400 @ 420 dpi, plus cold-launch check at 480 dpi = **360 dp**):
  - **M1**: All SVG icons render cleanly; `collapsed`/`half`/`full` detents, velocity drag, tab switching, Back `full -> half`; screenshots `out/build/step2-m1-v2-*.png`.
  - **M2**: 3D whole-house fit in `collapsed` and `half` (auto-raised/scaled), large yaw orbit stays unclipped, double-tap reset, tap-to-pick Living Room highlights room & syncs chip, 2D night/day, 3D day/tall walls, visible snowfall & meteor streak; screenshots `out/build/step2-m2-v2-*.png`, `out/build/step2-m2-2d-*.png`, `out/build/step2-m2-3d-*.png`, `out/build/step2-m3-360dp-full.png`.
  - **M3**: `LightCard` brightness & color-temp sliders drag cleanly (color temp `4000K -> 6400K`, preset chip auto-switches to `冷白 6500K`) without scrolling list or dragging sheet; expanded card stays expanded across `全屋关` / `撤销` rebuilds; `全屋关` -> 5 s undo banner -> `撤销` restores `9 / 14`; Back priority order verified (`expanded card -> collapsed card -> sheet full -> half -> collapsed`); background/resume (`KEYCODE_HOME` -> relaunch) clean with empty crash buffer; **360 dp** cold launch fits all header KPIs, scene chips, presets, quick actions, and nav bar with zero clipping/overlap; screenshots `out/build/step2-m3-*.png`.
  - Logcat after final M3 v2 build: zero `QQml`/QML errors, zero binding loops, zero GL errors, zero `FATAL`/`FORTIFY`.
- **Not verified on emulator (needs real phone)**: two-finger pinch zoom and two-finger pan (`adb input` lacks native multi-touch), `SnowfallItem` touch-breeze wake, 2D tap-to-select (implemented with `TapHandler`), audible sound playback / looping stop timing (emulator ran with `-no-audio`), phone FPS, real-device `SafeArea` cutouts, arm64-v8a release APK for Step 2.

Known bugs and unfinished work:
- **360 dp subtitle elision in shared `DeviceCardBase.qml`**: On exact 360 dp width, `客厅 · L1 · 亮度 80% · 冷白光` elides to `客厅 · L1 · 亮度 80...` because the 48 dp touch targets leave slightly less horizontal room next to the switch and chevron. Left untouched in Step 2 (shared file; Step 4 visual polish should evaluate shortening or wrapping only on Android/narrow widths).
- **Undo button color**: `ToastBanner` matches desktop `ControlPanel.qml` (`variant: "primary"`, `accentColor: Theme.accentLight`), which renders with `Theme.primary` (light blue `#A8C7FA`) because `CockpitButton` uses M3 role colors.
- **Blur fallback on emulator**: `gfxstream` renders `GlassSurface` as translucent dark tint without visible Gaussian blur; `tintOpacity: 0.84` keeps contrast readable. Re-check blur performance and appearance on a real phone in Step 4.
- **Step 2 M3 awaiting user approval** before Step 3 starts.

Conventions the next agent must follow:
- **Component inventory** (all under `mobile/qml/`, registered in `mobile/mobile.cmake` with matching `QT_RESOURCE_ALIAS` under URI `SmartHomeHouse`):
  - `components/BottomSheet.qml` — 3-detent sheet (`collapsed`/`half`/`full`); exposes `sheetState`, `visualHeight`, `coveredHeight`, `snapTo(state, animate)`, `stepDown()`, and slots `roomRowContent`, `bodyContent`, `toastContent`, `quickActionsContent`.
  - `components/BottomNavBar.qml` — 4 tabs (`0: 设备`, `1: 场景`, `2: 日志`, `3: 设置`), `barHeight: Math.max(Theme.tabBarHeight, 56)`.
  - `components/RoomChipRow.qml` — single room row fed by `homeBackend.rooms`; emits `roomSelected(roomName)`.
  - `components/ViewToolbar.qml` — right-edge floating `2D/3D`, day/night, full-walls pill.
  - `components/ToastBanner.qml` — frosted toast with 5 s countdown bar, `撤销`, close.
  - `components/QuickActionsBar.qml` — current room light toggle, `全屋开`, `全屋关`.
  - `scene/HouseScene3D.qml` / `scene/HousePlan2D.qml` — scenic views driven by `topInset` and `coveredHeight`.
  - `pages/LightReferencePage.qml` — reference host for `DeviceCardFactory`.
  - `pages/TabPlaceholder.qml` — placeholder to replace in Step 3.
- **How a tab page plugs into the sheet**:
  - Replace the matching `TabPlaceholder` inside `BottomSheet.bodyContent` (`Item { id: tabHost }`) in `MobileMain.qml`.
  - Follow the cross-fade pattern: `anchors.fill: parent`, `readonly property bool activePage: rootWindow.currentTab === N`, `visible: activePage || opacity > 0.001`, `opacity: activePage ? 1 : 0`, `z: activePage ? 2 : 1`, and `Behavior on opacity` using `Theme.motionTabInMs` / `Theme.motionTabOutMs` + `Theme.motionStateCurve`.
  - Keep `showRoomAndScenes: rootWindow.currentTab === 0` so scene/room rows show only on `设备` (and scenes remain visible in `collapsed` header).
  - Always give scrollable pages `clip: true`, `flickableDirection: Flickable.VerticalFlick`, and do **not** put `DragHandler` on the tab body so sheet drag stays restricted to handle/header.
- **Spacing values**:
  - Page horizontal padding: `Theme.space4` (16 dp). Vertical list padding/gap: `Theme.space3` (12 dp). Inline/chip gaps: `Theme.space2` (8 dp). Toolbar internal gap: `Theme.space1` (4 dp).
  - Minimum touch target: `Theme.hitTarget` (`48` on Android, `40` on desktop).
  - Bottom sheet detents: `collapsedHeight = headerBlock.implicitHeight`, `halfHeight = round(availableSpan * 0.50)`, `fullHeight = availableSpan` (between `safeTop + Theme.space2` and `navBar.height + keyboardInset`).
  - `quickActionsContent` inside `BottomSheet` **must** expose `implicitHeight` (never rely on `childrenRect.height` inside `ColumnLayout`, which causes binding loops).
- **How to show a toast**:
  - Call `rootWindow.run(error, soundId, okMessage)` for backend calls (handles `SoundManager.Error` vs success sound automatically), or `rootWindow.showToast(message, "success" | "error" | "undo")`.
  - For undoable batch operations, populate `rootWindow.undoSnapshot = rootWindow.snapshotDevices(predicate)` before calling `showToast(msg, "undo")`; `executeUndo()` restores each `{ id, on }`.
- **How to show a confirmation & wire Back-key priority**:
  - Delete actions inside cards reuse `DeviceCardBase`'s inline `confirmingDelete` (`取消` / `确认删除`).
  - For any modal dialog/popup added in Step 3, check it **first** inside `rootWindow.canHandleBack()` and `rootWindow.handleBack()` (before card/form collapse and before `bottomSheet.stepDown()`). Keep the press/release handling in `safeRoot.Keys`.
- **How to add a device card**:
  - Do **not** rebuild custom card wrappers when the shared card fits at 360 dp: reuse `DeviceCardFactory` inside `Flickable` + `Column` + `Repeater` (as in `LightReferencePage.qml`), passing `device`, `backend`, `soundManager`, `expanded: page.expandedDeviceId === String(modelData.id)`, `roomTemperature`, and `hasRoomTemperature`.
  - Keep `expandedDeviceId` as a string ID on the page (not an index or object reference) so the expanded card stays expanded across backend model rebuilds.
  - Keep `QT_ANDROID_NO_EXIT_CALL=1` in `mobile/main.cpp` and `android:enableOnBackInvokedCallback="false"` in `mobile/android/AndroidManifest.xml`.

## Step 3 - DeepSeek - 2027-01-01

Done:
- Implemented the 设备 page by adapting the desktop page: search by ID / name / room with clear, room filter indicator and 看全屋, both empty states, one expanded card at a time, add-device form (room, all 8 types, ID, name), inline delete confirmation, and automatic re-focus of the expanded card and add form across backend model rebuilds.
- Reused the shared `DeviceCardFactory` for all 8 card types; Lights, AC, Curtain, Sensor, DoorLock, CeilingFan, SmartTV and AirPurifier render at phone width. Added and exercised CeilingFan (`F9`), SmartTV (`T10`) and AirPurifier (`P11`) through the real form; fan speed/power, TV power/input source and purifier mode/power all update the backend and KPI counters.
- Implemented 场景 with scene cards, expandable action summary, enable switches, 执行, custom scene creation, custom scene actions with the smart value editor, add-action collapse, and Back handling. Implemented 日志 with device/scene KPIs, per-room bars, operation log and 全部 / 场景 / 错误 filters. Implemented 设置 with room management (全开 / 全关 / 查询 / delete confirmation / add room / 查询全屋状态), storage, audio, sky effects, touch-worded tips, a 重播启动动画 button wired to a Step-4 hook, and 退出程序.
- Added `MobileStorage` to resolve relative configuration names under `QStandardPaths::AppDataLocation` without changing shared persistence code. Verified the required sequence on the emulator: save a modified 17-device state (`F9/T10/P11`), force-stop, reopen (default 14 devices), load `smarthome.txt`, and confirm the full 17-device state returns (`12 / 17` on). The file lives at `files/smarthome.txt` relative to AppDataLocation, not the working directory.
- Fixed mobile keyboard handling discovered during runtime testing: `adjustResize` manifest mode, `KeyboardScrollView` (`ensureItemVisible` plus immediate and 180 ms delayed focus pass), DPR conversion of Qt's physical-pixel keyboard rectangle in `MobileMain`, auto-expand of the half sheet when the IME appears, `navBar.bottomInset = safeBottom + keyboardInset`, and `bottomSheet.bottomInset = navBar.height`. Focused device ID/name, room-name and scene-name fields stay visible above the keyboard on the emulator.
- Made `CockpitCombo` popup lists touch-scrollable on Android via a mobile-only opt-in (`closeOnBack: true`) while leaving the desktop stock interactive list and default behavior unchanged. Back closes an open popup without collapsing the sheet. The 8-type picker now reaches 吊扇 / 电视 / 空气净化器; 温度传感器, 门锁 and 吊扇 were also scrolled through and selected.
- Verified Back priority for expanded device/scene states, add forms, room delete confirmation and combo popups. Fixed the earlier invalid `collapseExpanded`/`activePage` references; final new-code `adb logcat` checks were clean. The only shared warning seen during testing is the pre-existing `SensorCard` binding-loop warning described below.
- Final desktop rebuild and tests after the shared `CockpitCombo` change: **4/4 tests passed**. Final Android x86_64 debug build succeeded and was exercised on the API 36 emulator. Final arm64-v8a release build succeeded and was aligned/debug-signed.

Files added:
- `mobile/storage/MobileStorage.h`
- `mobile/storage/MobileStorage.cpp`
- `mobile/qml/components/KeyboardScrollView.qml`
- `mobile/qml/pages/DevicePage.qml`
- `mobile/qml/pages/ScenePage.qml`
- `mobile/qml/pages/LogPage.qml`
- `mobile/qml/pages/SettingsPage.qml`
- `mobile/qml/pages/RoomPage.qml`
- `mobile/qml/pages/StoragePage.qml`

Files changed (mark shared/desktop files with *):
- `mobile/qml/MobileMain.qml` - hosts the four Step-3 pages, keyboard inset and auto-expand, Back routing through page hooks, `replaySplash()` hook, room/device picking into `DevicePage`.
- `mobile/qml/components/BottomSheet.qml` - fresh geometry helper for state heights, optional sound suppression for automatic snap, keyboard-aware inset behavior.
- `mobile/mobile.cmake` - registers the new pages, `KeyboardScrollView`, and `MobileStorage` sources; removes the obsolete Step-2 placeholder/reference pages from the target list (their files remain on disk).
- `mobile/main.cpp` - exposes `mobileStorage` as a QML context property.
- `mobile/android/AndroidManifest.xml` - final keyboard mode is `android:windowSoftInputMode="adjustResize"`.
- `qml/components/common/CockpitCombo.qml` * - mobile-only opt-in popup touch scrolling/selection and Back close; desktop default `closeOnBack: false` keeps the stock behavior.
- `mobile-docs/PARITY_CHECKLIST.md` - Step-3 sections marked `[~] BUILT ONLY`; no phone verification claimed.
- `mobile-docs/HANDOFF.md` - this entry.

No changes were made to `core/`, `controllers/`, `persistence/`, `app/`, `qml/Main.qml`, desktop pages, device cards or theme. `CMakeLists.txt`, `qml/theme/Theme.qml` and `qml/theme/SvgIcon.qml` were already modified in the working tree by Steps 1-2 and were not changed by Step 3.

How to build and run:
- Android arm64-v8a release (cache from Step 1):

```
cmd.exe /c out\build\step1-build-android.cmd
```

Final signed artifact: `out\build\artifacts\SmartHomeMobile-step3-arm64-release.apk` (129,875,248 bytes, SHA-256 `14BE39DB8F5900E4E2571F620C6438F7EB69D9E51ADE6CE073011F1D5F0E7705`, debug keystore, v3 signature verified). Install with:

```
D:\Android\SDK\platform-tools\adb.exe install -r out\build\artifacts\SmartHomeMobile-step3-arm64-release.apk
```

- Android x86_64 debug used for all Step-3 runtime verification:

```
cmd.exe /c out\build\step1-build-android-x86.cmd
D:\Android\SDK\platform-tools\adb.exe -e install -r D:\SmartHomeHouse-step1-src\out\build\step1-android-x86-debug-short\android-build\build\outputs\apk\debug\android-build-debug.apk
D:\Android\SDK\platform-tools\adb.exe -e shell am start -n com.stormlu.smarthomehouse/org.qtproject.qt.android.bindings.QtActivity
```

- Desktop build and existing tests:

```
cmd.exe /c out\build\desktop-final-check.cmd
```

Final logs: `out\build\step3-final-desktop-check.log` (4/4) and `out\build\step3-final-arm64-build.log` (BUILD SUCCESSFUL).

VERIFIED ON PHONE:
- None. No physical phone was connected; all runtime checks were on the API 36 x86_64 emulator with `-gpu host -no-audio`.

BUILT ONLY / NOT VERIFIED:
- **Android arm64-v8a release APK**: built and signed, not installed on a phone.
- **Desktop**: final rebuild and 4/4 existing tests passed after the shared `CockpitCombo` edit.
- **Android x86_64 debug (emulator runtime-verified, not a phone)**:
  - All four tabs render. Device page search/filter/clear/empty state, add/delete confirmation, expanded-card retention during state changes, type popup touch scrolling and selection, and device add of fan/TV/purifier were exercised.
  - CeilingFan: speed 高速 and power on updated to `3 档` / KPI. SmartTV: power and 输入源 TV updated to `正在显示 · TV`. AirPurifier: mode 强力 and power on updated PM2.5 from `42` to `6` and KPI to `12 / 17`, with no QML errors.
  - Scenes: 回家 executed (run count 1, KPI `9/14 -> 10/14`); custom `TestScene` created with one switch/open action and its expanded summary checked.
  - Logs: operation entries, scene-run count, room bars, 全部 / 场景 / 错误 filters, counts `12 / 6 / 0` and empty-filter message checked.
  - Settings: room 全开 / 全关 / 查询, add room `Study` with keyboard, Back cancel of delete confirmation, delete room, full-house report, save/load, force-stop/reopen/load persistence, mute toggle, both sky switches, touch tips.
  - Back: combo popup closes without collapsing the sheet; room delete confirmation cancels; a full sheet with no inner state collapses to half.
  - Focused fields for device ID/name, room name and scene name stayed visible with the Android keyboard open; final save/load and persistence flow were run after the final x86 build.
  - Final `adb logcat` check after switching through all four tabs produced no QML errors or warnings from the new code.
- **Not runtime-exercised in Step 3**: real-phone safe areas and IME behavior, audible sound output / volume slider / no-audio-device message (emulator ran with `-no-audio`), DoorLock 0.9 s press/release, curtain drag, AC mode/fan animation, Sensor sparkline appearance, scene action editor branches other than the switch/open action, quick-action undo, `退出程序`, and Step-3 layouts at 360 dp. Step-2 already exercised the light sliders and 360 dp shell.

Known bugs and unfinished work:
- `MobileMain.replaySplash()` is intentionally an empty hook for Step 4; the 重播启动动画 button currently emits `replaySplashRequested` but has no visible animation until Step 4 connects the startup overlay.
- Pre-existing `SensorCard` shared-component warning: `Binding loop detected for property "sparklinePoints"` (seen once when the default house first instantiated the sensor card). It is not in Step-3 code; the sensor reading/sample/note render, but the two-sample sparkline was visually minimal on the emulator. Verify on a phone and fix only if needed in the card itself.
- At the emulator's 411 dp width, the compact AirPurifier subtitle elides after `PM2.5 42…` / `PM2.5 6 (…`; the expanded description shows the full mode and `µg/m³`. The Step-2 known 360 dp card-subtitle elision also remains in shared `DeviceCardBase`.
- `pages/TabPlaceholder.qml` and `pages/LightReferencePage.qml` are unused Step-2 leftovers (not registered in `mobile/mobile.cmake`); keep or remove in a later cleanup, not during Step 3.
- The arm64 APK is debug-keystore signed, same as Step 1, not store-signed. Real-phone IME, multi-touch, FPS and cutout behavior still need Step 5 QA on hardware.

Conventions the next agent must follow:
- **Page structure**: mobile pages live in `mobile/qml/pages/` and import `../components`, `../components/common` and `../components/devices`. They are registered in `mobile/mobile.cmake` with matching `QT_RESOURCE_ALIAS`; always add both. Shared resource aliases for common controls and device cards already exist.
- **Keyboard**: keep the manifest at `adjustResize`. `MobileMain.safeRoot.keyboardInset` converts Qt's physical-pixel `keyboardRectangle.height` using `screen.devicePixelRatio` and subtracts `safeBottom`; `navBar.bottomInset` is `safeBottom + keyboardInset`, and `bottomSheet.bottomInset` is `navBar.height`. Do not double-subtract. Any new page/form with text fields must be wrapped in `KeyboardScrollView` (desktop copies cannot remain plain `ScrollView`/`Flickable` with inputs); it ensures focus immediately and again after 180 ms. Do not remove the delayed pass.
- **Combo boxes**: `qml/components/common/CockpitCombo.qml` is shared. `closeOnBack: false` is the desktop default and keeps the stock interactive `ListView`. Every mobile `CockpitCombo` must set `closeOnBack: true`; that enables the mobile touch MouseArea (scroll/drag/select), Back close, and `interactive: false` to avoid competing flick handlers. Without it, Android touch scrolling in the popup may not work.
- **Back-key priority**: pages expose `canHandleBack()` / `handleBack()`; `MobileMain` checks the active page before collapsing the sheet. Preserve the existing order: scene add-action/expanded scene, device expanded card/add form, room delete confirmation, then sheet collapse. Combos handle their own Back while their popup list has focus. If adding another page popup/form in Step 4, wire it into the same hooks.
- **Storage**: use the injected `mobileStorage.resolvePath(name)` for any relative configuration path; never rely on the process working directory. Shared persistence stays untouched.
- **Device forms/cards**: keep using `DeviceCardFactory` and desktop strings/ranges/sounds. The mobile add-device type combo has all 8 types and needs the raised form / scrollable popup when exercising the lower entries. Preserve `expandedDeviceId` as a string so backend model rebuilds do not collapse the card; add-form focus must survive rebuilds too.
- **Testing**: build x86 with `out\build\step1-build-android-x86.cmd`, desktop with `out\build\desktop-final-check.cmd` (4 tests), arm64 with `out\build\step1-build-android.cmd`, then align/sign with `zipalign` + `apksigner` as in Step 1. Run on a phone before marking any checklist item `[x] VERIFIED ON PHONE`; emulator results are not phone verification.

## Step 4 - DeepSeek - 2027-01-01

Done:
- Added a portrait splash overlay inside `MobileMain.qml` (not a second window). `StartupSplash.qml` ports the desktop five-act storyboard, timing, blueprint drawing, title, progress bar and version line, and scales the hero with `Math.min` for narrow/wider screens.
- Added `MobileStartupFlow` with the desktop-compatible `status`, `progress`, `version`, `qtVersion`, `active`, `mainWindowVisible`, `start()`, `requestSkip()`, `requestReplay()` and `playSplashCue()` surface. Stages yield to the event loop; `就绪` waits for the first real scene frame. The minimum-display clock starts after QML reports its first painted splash tick, so slow first frames cannot cut the story short.
- Handover fades the opaque splash over 320 ms while the real UI is already visible behind it; `HouseScene3D.playIntro()` then runs the same camera grow-in and pitch interpolation as desktop. Settings → `重播启动动画` calls `requestReplay()` and replays the same overlay/timeline. Tap, Back, and the desktop-compatible flow support skip; the two sound cues (`connect`, `ready`) fire from the same storyboard moments.
- Backgrounding pauses the Qt animation timeline and C++ minimum/fade timers; returning resumes without skipping content. The splash cannot finish while the app is inactive.
- Added Android 12+ launch theme/resources with the splash dark background and an adaptive launcher icon derived from `resources/icons/app.png` (mipmaps mdpi–xxxhdpi plus adaptive foreground/background). The emulator's native launch screen shows the icon on dark navy with no white flash.
- Added Android animator-scale detection in `mobile/main.cpp` and injected `systemAnimationsEnabled`. With the emulator's global `animator_duration_scale` set to `0`, replay jumps directly to the fully drawn static splash (all storyboard progress at 100%) and grow-in is immediate; feedback text/status remains. Restored the scale to `1` afterwards.
- Fixed a Step-3/4 interaction bug found during polish: swiping inside the open sheet rotated/panned the house behind it because scene-wide `DragHandler`/`PinchHandler`/`TapHandler` were attached to the full-window scene. Both `HouseScene3D.qml` and `HousePlan2D.qml` now attach those handlers to a `gestureSurface` bounded to the uncovered part of the scene. Verified Settings scrolls to the bottom without changing camera orientation, and swiping the uncovered scene still orbits the house; verified the same in 2D mode.

Files added:
- `mobile/startup/MobileStartupFlow.h`
- `mobile/startup/MobileStartupFlow.cpp`
- `mobile/qml/components/StartupSplash.qml`
- `mobile/android/res/values/colors.xml`
- `mobile/android/res/values/styles.xml`
- `mobile/android/res/values-v31/styles.xml`
- `mobile/android/res/drawable/splash_background.xml`
- `mobile/android/res/mipmap-anydpi-v26/ic_launcher.xml`
- `mobile/android/res/mipmap-anydpi-v26/ic_launcher_round.xml`
- `mobile/android/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher*.png`
- `mobile-docs/screenshots/step4/` (selected before/after and startup-sequence evidence)

Files changed (mark shared/desktop files with *):
- `mobile/qml/MobileMain.qml` - startup overlay instance/insets/app-active binding, fade, replay/skip routing, first-frame notification, scene grow-in on handover finish, system animation timeline pause/resume.
- `mobile/qml/scene/HouseScene3D.qml` - `playIntro()` explicit grow-in entry; no automatic intro at component completion; `gestureSurface` limits scene gestures to the uncovered viewport.
- `mobile/qml/scene/HousePlan2D.qml` - `gestureSurface` limits plan rotation/pan/pinch to the uncovered viewport.
- `mobile/main.cpp` - constructs/injects `MobileStartupFlow`, active-state forwarding, Android animator-scale JNI helper and `systemAnimationsEnabled`.
- `mobile/mobile.cmake` - registers startup sources and `StartupSplash.qml`.
- `mobile/android/AndroidManifest.xml` - launch theme and adaptive launcher icons.
- `mobile-docs/PARITY_CHECKLIST.md` - startup section marked `[~] BUILT ONLY`.
- `mobile-docs/HANDOFF.md` - this entry.

No changes were made to `core/`, `controllers/`, `persistence/`, desktop `app/` or desktop `qml/` in Step 4. Only mobile files were touched.

How to build and run:
- Android x86_64 debug used for all Step-4 runtime checks:

```
cmd.exe /c out\build\step1-build-android-x86.cmd
D:\Android\SDK\platform-tools\adb.exe -e install -r "out\build\step1-android-x86-debug-short\android-build\build\outputs\apk\debug\android-build-debug.apk"
D:\Android\SDK\platform-tools\adb.exe -e shell am start -n com.stormlu.smarthomehouse/org.qtproject.qt.android.bindings.QtActivity
```

- Important emulator note: run the AVD with `-gpu host` (the host-GPU run used an AMD Radeon adapter). The `-gpu swiftshader_indirect` software renderer produced broken lime-green Qt Quick 3D geometry, corrupt Qt Quick Shapes and missing glass surfaces even with the original Step-3 code and no splash instance. Switching the emulator to host GPU made all rendering correct immediately; this was an emulator/SwiftShader issue, not an app bug.
- Desktop build and existing tests: `cmd.exe /c out\build\desktop-final-check.cmd` → `out\build\step4-final-desktop-check.log`, **4/4 passed**.
- Android arm64-v8a release build: `cmd.exe /c out\build\step1-build-android.cmd` → `out\build\step4-final-arm64-build.log`, BUILD SUCCESSFUL. Final aligned/debug-signed artifact: `out\build\artifacts\SmartHomeMobile-step4-arm64-release.apk` (130,593,056 bytes, SHA-256 `4B3A56DDB0DAC552DE0D958D4D5F3F0CEB8ADB3E7D5C1BB06F5EFB81EC1F7A21`, v3 signature verified, debug keystore only).

VERIFIED ON PHONE:
- None. No physical phone was connected; all Step-4 runtime checks are on the API 36 x86_64 emulator (host GPU, `-no-audio`). Emulator evidence is not phone verification.

BUILT ONLY / NOT VERIFIED:
- **Final arm64-v8a release APK**: built, aligned, debug-keystore signed and signature-verified; not installed on a phone.
- **Desktop**: rebuilt and 4/4 existing tests passed (`out\build\step4-final-desktop-check.log`).
- **Android x86_64 debug on host-GPU emulator**:
  - Cold launch reached the native Android launch screen (icon on dark background, no white flash), then the in-app splash sequence: grid/status, blueprint drawing, device icons/connections, title/subtitle, progress/version lines, fade into the intro camera grow.
  - Replay from Settings rendered the full sequence again and reset the 3D intro; tapping the splash and pressing Back while it was running both skipped immediately to the main UI.
  - Backgrounding during replay paused at the splash; returning resumed the remaining story and the main UI appeared afterwards (checked early and settled screenshots).
  - Reduced motion (`animator_duration_scale=0`): replay showed the fully drawn static splash immediately and stayed static until handover; QML/Android logs had no new errors.
  - Day/night: toggled to day, replayed splash; UI returned in day mode with grow-in. Splash art is intentionally the same dark blueprint art in both modes.
  - Settings scrolling: swipe inside sheet no longer rotates the 3D house; swipe on uncovered scene still orbits. 2D mode swipe in uncovered scene still pans/zooms. Faint diagonal line in a screenshot is the pre-existing glass reflection decoration, not a rendering failure.
  - Adaptive sizes with `wm size`/`wm density`: 360 dp narrow (`720x1600/320`, splash grid/blueprint/icons/title all fit without clipping; main shell fits) and 480 dp wider (`1080x2400/360`, splash scales up and main shell fits). Restored `wm size reset`/`wm density reset` afterwards.
- **Not runtime-exercised in Step 4**: audible verification of the two splash cues (emulator ran `-no-audio`; code paths mirrored from desktop), real-phone cutouts/system bars, real-phone frame rate/thermal behavior, and launcher icon behavior on OEM launchers.

Known bugs and unfinished work:
- Step 3's known limitations remain (real-phone checks, SensorCard shared `sparklinePoints` binding-loop warning, summary subtitle elision at 360 dp, debug-signed release). No new Step-4 functional bug is known.
- Do not diagnose rendering artifacts on the software SwiftShader emulator as app bugs; use host GPU for visual checks.
- `out/build/screenshots` working captures are ignored; only selected evidence was copied into `mobile-docs/screenshots/step4/`.

Conventions the next agent must follow:
- Startup timing lives in `MobileStartupFlow` (`kMinimumVisibleMs=2600`, `kFadeDurationMs=320`); do not start the minimum timer before `notifySplashPresented()` from QML. Keep `onSceneFrameReady()` before `就绪`.
- Keep the splash as an overlay in `MobileMain`, not a separate window. Connect `onHandoverStarted` → QML fade and `onHandoverFinished` → `houseScene.playIntro()`. Route `canHandleBack()`/`handleBack()` through `startupState.requestSkip()` while active.
- Scene drag/pinch/tap handlers belong on `gestureSurface` in both scenes, not on the full-window root; otherwise sheet scrolling moves the camera.
- Use a host-GPU emulator for all future visual checks. `adjustNothing` must never return.

## Step 5 - DeepSeek - 2027-01-01

Done:
- Completed the full Step-5 audit on the API 36 x86_64 host-GPU emulator. Sent the required
  before-fix table covering startup, handover, replay/skip, background pause/resume,
  reduced motion, narrow/wider layouts, Settings scrolling versus scene gestures,
  save/load and malformed files, empty states, all-on/all-off/undo, rapid toggling,
  duplicate/invalid form input, keyboard tab switching, and lifecycle sound handling.
- Fixed stale room filtering: `MobileMain.clearStaleRoomSelection()` clears the selected
  room when it is no longer present after a backend rebuild (including room deletion),
  clears 3D room focus and repaints 2D. Verified by selecting 客厅, deleting it in Settings,
  and confirming DevicePage returned to 全屋 with no stale banner/search placeholder.
- Fixed keyboard surviving a tab switch: `BottomNavBar` now hides the IME and releases text
  focus before changing tabs. Verified Device search `L1` → switch to 场景 hides the
  keyboard and renders the full scene page; Back returns to 设备 with `L1` retained but
  unfocused and the keyboard still hidden.
- Fixed background loop handling: `Window.active` did not change on this Android run, so
  `MobileMain` now listens to `startupState.applicationActiveChanged` (fed by the existing
  Qt application-state hook) and calls `audio.stop()` for `AcFan` / `CurtainMotor`.
  `stopLoop()` was replaced here because its fade uses the Qt animation clock, which is
  suspended after Android backgrounds the app. Diagnostic logs confirmed the inactive
  handler ran and `SoundManager::stop` reached `QSoundEffect` with `isPlaying() == true`.
- Rechecked missing and damaged configuration: missing file produced
  `文件不存在：/data/user/0/com.stormlu.smarthomehouse/files/smarthome.txt`; invalid content
  produced `文件格式错误：illegal number`; current state stayed `9 / 14`. A fixture missing
  `"version"` was also safely rejected. Valid one-room/one-device fixture (`version: 1`)
  loaded (`1 / 1`, room temperature `--`), then deleting its only device (`0 / 0`) and only
  room completed without a crash. Submitting the add-device form with no rooms showed
  `房间或类型无效`; empty ID/name showed `ID 和名称不能为空`; duplicate ID `L1` showed
  `设备 ID 冲突：L1`.
- Stress: rapid alternating 全屋关 / 全屋开 taps left the final backend/UI state consistent
  (`14 / 14`), all-off reached `0 / 14`, and undo restored `14 / 14` after settling.
  On the x86 emulator, sequential batch operations over 14 devices take several seconds;
  the UI is not frozen, but phone performance has not been measured. An initial suspicion
  that 撤销 was broken was disproved with temporary logs; all 9/14 snapshot entries were
  applied. No undo logic was changed; temporary debug logging was removed.
- Final clean uninstall + install of the final x86_64 APK was run. First launch created the
  default house and showed `9 / 14`, with no new QML errors or warnings. Final logcat
  checks in the audited flows were clean apart from the pre-existing shared SensorCard
  binding-loop warning (not reproduced after the clean install).
- Final builds passed: desktop rebuild + existing tests **4/4**
  (`out\build\step5-final-desktop-check.log`), x86_64 debug Android build
  (`out\build\step5-final-x86-build.log`), arm64-v8a release Android build
  (`out\build\step5-final-arm64-build.log`). Final release APK was aligned and signed with
  the local debug keystore, and `apksigner verify` passed with APK Signature Scheme v3.

Files added:
- `mobile-docs/ANDROID_BUILD.md` (release/install guide, emulator notes, clean-install
  commands, signing details and known hardware checks)

Files changed (mark shared/desktop files with *):
- `mobile/qml/MobileMain.qml` - clear stale room after backend changes, hide IME/release
  focus when switching tabs, and stop loops immediately on Qt application inactivity.
- `mobile-docs/PARITY_CHECKLIST.md` - all implemented sections now marked `[~] BUILT ONLY`;
  Step-5 note added. No item is claimed phone-verified.
- `mobile-docs/HANDOFF.md` - this Step-5 entry.

No changes were made to `core/`, `controllers/`, `persistence/`, `app/`, desktop `qml/`
or `CMakeLists.txt` in Step 5. A temporary diagnostic edit to `app/audio/SoundManager.cpp`
was fully reverted (verified by `git diff`); the final fix uses the existing
`SoundManager::stop()` API only.

How to build and run:
- See `mobile-docs/ANDROID_BUILD.md` for the complete guide. Summary:

```
cmd.exe /c out\build\step1-build-android-x86.cmd
cmd.exe /c out\build\step1-build-android.cmd
cmd.exe /c out\build\desktop-final-check.cmd
```

- Final signed arm64-v8a release artifact:
  `out\build\artifacts\SmartHomeMobile-step5-arm64-release.apk`
  (130,593,056 bytes, SHA-256
  `65A6780DC1E71CC76B05768DDAD6FF597B092D2E653F686A01E9F7434E6981CD`,
  v3 signature verified, debug keystore signer only).
- x86_64 emulator APK:
  `out\build\step1-android-x86-debug-short\android-build\build\outputs\apk\debug\android-build-debug.apk`.
- Emulator must use host GPU. Software SwiftShader produced false lime-green geometry,
  broken Shapes and missing glass surfaces; see the Step-4 note above.

VERIFIED ON PHONE:
- None. No physical phone was connected in Step 5. All runtime evidence is from the
  x86_64 API 36 emulator, so every checklist item remains `[~] BUILT ONLY`.

BUILT ONLY / NOT VERIFIED:
- **arm64-v8a release APK**: built, aligned, debug-keystore signed, v3 signature verified;
  not installed on a phone.
- **Desktop**: final rebuild and all 4 existing tests passed.
- **x86_64 host-GPU emulator**: startup/replay/skip/background/reduced-motion/day-light
  regression evidence from Step 4; Settings scroll versus scene gesture; missing/damaged
  config rejection; valid minimal config load; delete last device and last room; empty
  add-form validation; empty/duplicate ID validation; all-on/all-off/undo and rapid
  toggle stress; fixed keyboard tab switching; fixed stale-room clearing; final clean
  uninstall/install default launch. All checked flows completed without new QML errors.
- **Audible loop stop is not verified**: the app-level inactive handler fired and called
  `SoundManager::stop` for `AcFan` (QSoundEffect reported playing before stop), but the
  emulator ran with `-no-audio`; AAudio telemetry still listed the stream as `started`
  while backgrounded, so real-device audible silence/timing still needs a phone check.
- **Not runtime-exercised on hardware**: physical safe areas/cutouts, real IME behavior,
  true two-finger pinch/pan, phone FPS and thermal behavior, real audio cues/volume,
  DoorLock 0.9 s hold, curtain drag, OEM launcher icon and store signing.

Known bugs and unfinished work:
- The arm64 APK is debug-keystore signed, not store-signed; no release keystore was
  supplied.
- On the x86 emulator, bulk operations that apply 14 sequential controller commits
  (all-off + undo) take several seconds to visibly settle. Functional results are correct;
  measure on a phone before optimizing.
- Pre-existing Step-2/3 limitations remain: shared `SensorCard` `sparklinePoints`
  binding-loop warning, shared compact subtitle elision at 360 dp (fan/TV/purifier), and
  unused Step-2 page files. No new Step-5 functional bug is known after the fixes above.

Conventions the next agent must follow:
- Keep the Android lifecycle handling in `MobileMain`: `Window.active` was unreliable on
  the tested Android runtime, so `startupState.applicationActiveChanged` is the source for
  stopping loops. Use `audio.stop()` (not `stopLoop()`) when leaving the foreground because
  fade animations do not progress while the app is backgrounded.
- Keep `clearStaleRoomSelection()` connected to backend state changes and tab activation;
  any code that deletes rooms/devices must leave the room filter valid.
- Keep `Qt.inputMethod.hide()` + `safeRoot.forceActiveFocus()` in the tab-activation path;
  do not remove them when adding tabs.
- Reuse the release guide and signing verification in `ANDROID_BUILD.md`. Never report an
  emulator result as `VERIFIED ON PHONE`, and use host-GPU emulators for visual checks.
