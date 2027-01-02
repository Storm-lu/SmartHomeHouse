# SmartHomeHouse Android build and run

This is the release/install guide for the Android app. Start with
[README.md](README.md) for the documentation map and current status. The feature checklist
is in [PARITY_CHECKLIST.md](PARITY_CHECKLIST.md). For downloads, versions, the user manual
and shared architecture, use the [root README](../README.md).

## What you get

- Separate Android app: package `com.stormlu.smarthomehouse`, mobile version `1.0.0` /
  code `10000`. The mobile version is independent from the desktop `1.1.1` version.
- Target/compile SDK 36, portrait only, arm64-v8a release APK.
- Default house only, with its own app data. It does not read or write desktop data.
- First launch on a clean install creates the default 14-device house (`9 / 14` on).
- [Root README](../README.md) is the public download and checksum page; its Android
  release artifacts and this guide must stay in sync.

## Toolchain used on this host

- Windows with Visual Studio developer tools.
- Qt 6.11.2 Android kit with Qt Quick 3D and Qt Multimedia.
- Android SDK at `D:\Android\SDK`, platform/build-tools 36.
- Android NDK `27.2.12479018`.
- JDK 25 at `D:\JavaSDK\SDK25`. The host's actual JDK was 25 (not 21), and it built and
  signed successfully.
- Ninja at `D:\Qt\Tools\Ninja\ninja.exe`.

Qt's Android deployment fails when the source path contains spaces. This host uses a
directory junction:

```bat
if not exist "D:\SmartHomeHouse-step1-src" mklink /J "D:\SmartHomeHouse-step1-src" "D:\Qt Project\SmartHomeHouse\SmartHomeHouse"
```

The v1.0.0 builds were driven by local wrapper scripts under `out\build` (ignored by Git)
that point at that junction. They are not needed for a clean checkout; the equivalent
direct commands are below.

## Build commands

The commands below reproduce the recorded v1.0.0 configuration and build from a clean
checkout. Run them in a `cmd.exe` prompt. Paths reflect the host used for v1.0.0; adjust
them for your installations. They are documentation of the recorded toolchain and were
not re-run during the documentation-only cleanup.

```bat
:: Shared environment
call "D:\Vs\Products\Common7\Tools\VsDevCmd.bat" -arch=x64 -host_arch=x64
set "JAVA_HOME=D:\JavaSDK\SDK25"
set "ANDROID_SDK_ROOT=D:\Android\SDK"
set "ANDROID_HOME=D:\Android\SDK"
set "ANDROID_NDK_ROOT=D:\Android\SDK\ndk\27.2.12479018"

:: arm64-v8a release build
set "PATH=D:\Qt\6.11.2\android_arm64_v8a\bin;D:\Qt\6.11.2\mingw_64\bin;%PATH%"
call "D:\Qt\6.11.2\android_arm64_v8a\bin\qt-cmake.bat" -S "D:\SmartHomeHouse-step1-src" -B "D:\SmartHomeHouse-step1-src\out\build\step1-android-short" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_MAKE_PROGRAM="D:/Qt/Tools/Ninja/ninja.exe" -DANDROID_SDK_ROOT=D:/Android/SDK -DANDROID_NDK_ROOT=D:/Android/SDK/ndk/27.2.12479018 -DQT_ANDROID_ABIS=arm64-v8a -DSMART_HOME_BUILD_TESTS=OFF
"D:\Qt\Tools\CMake_64\bin\cmake.exe" --build "D:\SmartHomeHouse-step1-src\out\build\step1-android-short" --parallel

:: x86_64 debug build for the Android 16 emulator
set "PATH=D:\Qt\6.11.2\android_x86_64\bin;D:\Qt\6.11.2\mingw_64\bin;%PATH%"
call "D:\Qt\6.11.2\android_x86_64\bin\qt-cmake.bat" -S "D:\SmartHomeHouse-step1-src" -B "D:\SmartHomeHouse-step1-src\out\build\step1-android-x86-debug-short" -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_MAKE_PROGRAM="D:/Qt/Tools/Ninja/ninja.exe" -DANDROID_SDK_ROOT=D:/Android/SDK -DANDROID_NDK_ROOT=D:/Android/SDK/ndk/27.2.12479018 -DQT_ANDROID_ABIS=x86_64 -DSMART_HOME_BUILD_TESTS=OFF
"D:\Qt\Tools\CMake_64\bin\cmake.exe" --build "D:\SmartHomeHouse-step1-src\out\build\step1-android-x86-debug-short" --parallel
```

After changing shared QML, resources, core files or CMake, also rebuild the desktop app and
run the existing tests from the repository root in a desktop developer shell configured as
described in the [root README](../README.md#windows-桌面端):

```powershell
cmake --preset x64-debug -DSMART_HOME_BUILD_TESTS=ON
cmake --build out/build/x64-debug --target SmartHomeHouse tst_smarthome tst_layout tst_sky tst_audio
ctest --test-dir out/build/x64-debug --output-on-failure
```

The arm64 build produces:

```
out\build\step1-android-short\android-build\build\outputs\apk\release\android-build-release-unsigned.apk
```

The x86 emulator build produces:

```
out\build\step1-android-x86-debug-short\android-build\build\outputs\apk\debug\android-build-debug.apk
```

The recorded v1.0.0 runs redirected logs under `out\build`
(`mobile-v1.0.0-arm64-build.log` and `mobile-v1.0.0-desktop-check.log`, ignored by Git).
All 4 existing desktop test suites passed. The `ctest` result is 4/4 suites; QtTest's
43 passing items include 8 init/cleanup fixtures and correspond to 35 test functions.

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

- **Desktop:** rebuilt; 4/4 existing test suites pass (recorded v1.0.0 verification).
- **arm64-v8a release:** built, aligned, debug-signed, v3 signature verified. The existing
  final APK was clean-installed on a HONOR DNN-AN00 (Android 17 / API 37) and exercised
  on 2027-01-02; see `PARITY_CHECKLIST.md` for per-item `[x] VERIFIED ON PHONE` evidence.
- **x86_64 emulator debug:** runtime-verified on the API 36 host-GPU emulator; see
  `PARITY_CHECKLIST.md` for the checked feature set. Emulator evidence is not phone
  verification.
- **Physical phone:** tested on HONOR DNN-AN00 (Android 17 / API 37, arm64, 361 dp wide),
  which is above the Android 16 / API 36 baseline. The owner then completed all remaining
  verification on another phone and reported no problems (user-reported; second model and
  Android version not recorded). All implemented items are `[x] VERIFIED ON PHONE` in
  `PARITY_CHECKLIST.md`, with per-item provenance.

The APK and build logs under `out\build` are generated locally and are not committed.
This final documentation update (2027-01-02) did not rebuild or re-run any checks; it
records the phone-verification results provided by the owner and the agent-observed
evidence.
