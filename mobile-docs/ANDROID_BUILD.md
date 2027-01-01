# SmartHomeHouse Android build and run

This is the release/install guide for the Android app. Start with
[README.md](README.md) for the documentation map and current status. The feature checklist
is in [PARITY_CHECKLIST.md](PARITY_CHECKLIST.md).

## What you get

- Separate Android app: package `com.stormlu.smarthomehouse`, mobile version `1.0.0` /
  code `10000`. The mobile version is independent from the desktop `1.1.1` version.
- Target/compile SDK 36, portrait only, arm64-v8a release APK.
- Default house only, with its own app data. It does not read or write desktop data.
- First launch on a clean install creates the default 14-device house (`9 / 14` on).

## Toolchain used on this host

- Windows with Visual Studio developer tools.
- Qt 6.11.2 Android kit with Qt Quick 3D and Qt Multimedia.
- Android SDK at `D:\Android\SDK`, platform/build-tools 36.
- Android NDK `27.2.12479018`.
- JDK 25 at `D:\JavaSDK\SDK25`. The project notes mention JDK 21; this host's JDK 25
  built and signed successfully.
- Ninja at `D:\Qt\Tools\Ninja\ninja.exe`.

Qt's Android deployment fails when the source path contains spaces. This host uses a
directory junction:

```bat
if not exist "D:\SmartHomeHouse-step1-src" mklink /J "D:\SmartHomeHouse-step1-src" "D:\Qt Project\SmartHomeHouse\SmartHomeHouse"
```

All helper scripts under `out\build` point at that junction.

## Build commands

Run from a `cmd.exe` prompt:

```bat
:: Final arm64-v8a release build
call out\build\step1-build-android.cmd

:: x86_64 debug build for the Android 16 emulator
call out\build\step1-build-android-x86.cmd

:: Desktop build + existing tests (must also be run after shared/CMake changes)
call out\build\desktop-final-check.cmd
```

The arm64 build produces:

```
out\build\step1-android-short\android-build\build\outputs\apk\release\android-build-release-unsigned.apk
```

The x86 emulator build produces:

```
out\build\step1-android-x86-debug-short\android-build\build\outputs\apk\debug\android-build-debug.apk
```

Build logs are written wherever the caller redirects the command; this release used
`out\build\mobile-v1.0.0-arm64-build.log` and `out\build\mobile-v1.0.0-desktop-check.log`.
All 4 existing desktop tests pass.

## Signing the release APK

The release APK is aligned and signed with the local Android debug keystore. It is
installable for testing, but it is **not store-signed**.

```bat
D:\Android\SDK\build-tools\36.0.0\zipalign.exe -f -p 4 ^
  out\build\step1-android-short\android-build\build\outputs\apk\release\android-build-release-unsigned.apk ^
  out\build\artifacts\SmartHomeMobile-v1.0.0-arm64-release-aligned.apk

D:\Android\SDK\build-tools\36.0.0\apksigner.bat sign ^
  --ks "%USERPROFILE%\.android\debug.keystore" --ks-key-alias androiddebugkey ^
  --ks-pass pass:android --key-pass pass:android ^
  --out out\build\artifacts\SmartHomeMobile-v1.0.0-arm64-release.apk ^
  out\build\artifacts\SmartHomeMobile-v1.0.0-arm64-release-aligned.apk

D:\Android\SDK\build-tools\36.0.0\apksigner.bat verify --verbose --print-certs ^
  out\build\artifacts\SmartHomeMobile-v1.0.0-arm64-release.apk
```

Current final artifact:

- `out\build\artifacts\SmartHomeMobile-v1.0.0-arm64-release.apk`
- 130,593,056 bytes
- SHA-256 `BDC84CE91E808145C74B582FD55BB239368215266125B18113A8E0A58E33839F`
- APK Signature Scheme v3 verified, one signer: `CN=Android Debug`

## Install and run

For an arm64 phone:

```bat
D:\Android\SDK\platform-tools\adb.exe install -r out\build\artifacts\SmartHomeMobile-v1.0.0-arm64-release.apk
D:\Android\SDK\platform-tools\adb.exe shell am start -n com.stormlu.smarthomehouse/org.qtproject.qt.android.bindings.QtActivity
```

For the x86_64 API 36 emulator:

```bat
D:\Android\SDK\platform-tools\adb.exe -e install -r out\build\step1-android-x86-debug-short\android-build\build\outputs\apk\debug\android-build-debug.apk
D:\Android\SDK\platform-tools\adb.exe -e shell am start -n com.stormlu.smarthomehouse/org.qtproject.qt.android.bindings.QtActivity
```

### Clean install check

On an arm64 phone:

```bat
D:\Android\SDK\platform-tools\adb.exe uninstall com.stormlu.smarthomehouse
D:\Android\SDK\platform-tools\adb.exe install out\build\artifacts\SmartHomeMobile-v1.0.0-arm64-release.apk
D:\Android\SDK\platform-tools\adb.exe shell am start -n com.stormlu.smarthomehouse/org.qtproject.qt.android.bindings.QtActivity
```

On the x86_64 emulator (the build used for the recorded clean-install check):

```bat
D:\Android\SDK\platform-tools\adb.exe -e uninstall com.stormlu.smarthomehouse
D:\Android\SDK\platform-tools\adb.exe -e install -r out\build\step1-android-x86-debug-short\android-build\build\outputs\apk\debug\android-build-debug.apk
D:\Android\SDK\platform-tools\adb.exe -e shell am start -n com.stormlu.smarthomehouse/org.qtproject.qt.android.bindings.QtActivity
```

Uninstalling removes the app's separate data. A clean install must show the startup
animation and then the default house with `9 / 14` devices on. The recorded clean-install
check used the x86_64 emulator build; the arm64 APK has not been run on a phone.

## Emulator notes

Use a host-GPU API 36 AVD, for example:

```bat
D:\Android\SDK\emulator\emulator.exe -avd Medium_Phone_API_36 -no-snapshot -no-boot-anim -gpu host -no-metrics
```

Do **not** use `-gpu swiftshader_indirect` for visual checks. On this host SwiftShader
rendered broken lime-green 3D geometry, corrupt Shapes and missing glass surfaces even with
original code; the same APK was correct with host GPU.

The emulator was run with `-no-audio`. Audible sound, loop fade/stop timing, real cutouts,
real two-finger gestures and phone frame rate still need a physical-phone check.

To check reduced motion:

```bat
D:\Android\SDK\platform-tools\adb.exe -e shell settings put global animator_duration_scale 0
:: replay the startup animation, then restore:
D:\Android\SDK\platform-tools\adb.exe -e shell settings put global animator_duration_scale 1
```

To check adaptive widths, temporarily use `wm size` / `wm density`, then restore both with
`wm size reset` and `wm density reset`. Tested: 360 dp narrow (`720x1600`, density 320) and
480 dp wider (`1080x2400`, density 360).

## App data

- Settings file: `files/smarthome.txt` under `QStandardPaths::AppDataLocation`
  (`/data/user/0/com.stormlu.smarthomehouse/files/smarthome.txt`).
- Operation log: `/data/user/0/com.stormlu.smarthomehouse/files/logs/operations.log`.
- Save Configuration and Load Configuration in Settings use those app-private paths; the
  app never relies on the process working directory.

## Release verification status

- **Desktop:** rebuilt; 4/4 existing tests pass.
- **arm64-v8a release:** `BUILT ONLY`; built, aligned, debug-signed, v3 signature verified.
  Not installed on a physical phone.
- **x86_64 emulator debug:** runtime-verified on the API 36 host-GPU emulator; see
  `PARITY_CHECKLIST.md` for the checked feature set. Emulator evidence is not phone
  verification.
- **Physical phone:** `NOT VERIFIED` (no phone connected).

The APK and build logs under `out\build` are generated locally and are not committed.
