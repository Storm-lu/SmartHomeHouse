# Step 1 (DeepSeek): Android build foundation

## Goal
An Android app that builds, installs and shows the default 3D house on my phone.
The desktop app builds and behaves exactly as before.

## Read first
`AGENTS.md`, `CMakeLists.txt`, `CMakePresets.json`, the desktop startup code in `app/`,
`controllers/SmartHomeController.h`, `qml/Main.qml` (the 3D scene and camera),
`qml/house.js`, and the theme QML files.

## Before editing
Give me a short plan: files to add or change, the CMake structure, and risks.
Wait for my approval.

## Tasks

### 1. Split the root CMakeLists.txt
- Keep `smarthome_core`, the QML source lists and the resource alias properties shared.
- Put desktop-only parts (`qt_add_executable(SmartHomeHouse ...)`, its `qt_add_qml_module`,
  link libraries, resources, Windows `.rc`) behind `if(ANDROID) ... else() ... endif()`.
  The desktop `qt_add_executable` currently sits above the QML lists, so it has to move.
- For Android use `include(mobile/mobile.cmake)`, NOT `add_subdirectory`.
  `set_source_files_properties` is directory-scoped by default, and the QML aliases must apply.
- Check that nothing Windows-only reaches the Android build.

### 2. `mobile/mobile.cmake`
- Target `SmartHomeMobile` with `qt_add_qml_module`, `URI SmartHomeHouse`, `VERSION 1.0`,
  so that existing `import SmartHomeHouse` lines keep working.
- Include what the app will reuse: theme, common components, device cards, sky QML,
  audio and sky C++ sources, `house.js`, fonts, icons, sounds.
- Set resource aliases so that `house.js` and the mobile QML resolve the same way the
  desktop files do.
- Link `smarthome_core`, Qt6 Quick, Quick3D, QuickControls2 and Multimedia.
- Set the package name `com.stormlu.smarthomehouse` and take the version from the project.
  Check the Qt 6.11 documentation for the exact CMake properties.

### 3. `mobile/main.cpp`
- Set the organization and application names before anything uses `QSettings`.
- Load fonts with the existing font helper.
- Create the same services the desktop creates for the control panel (`SmartHomeController`,
  `SoundManager`, `SkySettings`) and expose them to QML under the SAME names
  (for example `homeBackend`), so shared QML works unchanged.
- Do not compile desktop window code, the splash controller, the editor or the house library.

### 4. `mobile/qml/scene/HouseScene3D.qml`
COPY the default-house 3D scene out of `qml/Main.qml`. Do not edit or refactor `Main.qml`.
- Include walls, furniture, doors, windows, room lights that follow device state, air
  conditioner halos, curtains, the door lock indicator and the camera grow-in animation.
- Public interface for step 2: `yaw`, `pitch`, `distance`, `nightMode`, `fullWalls`,
  `pick(x, y)`, `focusRoom(name)`, signals `roomPicked(name)` and
  `devicePicked(roomName, deviceId)`.
- Portrait default view: rotate about 90 degrees so the long side of the house runs
  vertically. Compute the camera distance from the view's aspect ratio so the whole house
  fits. No unexplained magic numbers.
- Only a basic one-finger rotate is needed now. Step 2 owns gestures.

### 5. `mobile/qml/MobileMain.qml`
Full-screen window, desktop background color, `HouseScene3D`, safe-area margins, and a
temporary debug label showing the device count from `homeBackend`.

### 6. Android package
Add `mobile/android/` with a manifest based on Qt's template, locked to portrait.

### 7. Performance
Measure the frame rate on the phone and tell me how you measured it. If it is not smooth,
reduce anti-aliasing, ambient occlusion or shadow quality in the MOBILE copy only,
and report each change.

## Done when
- [ ] Desktop builds, runs as before, and existing tests pass
- [ ] Android APK builds and installs
- [ ] The house renders with correct colors, and Chinese text uses the bundled font
- [ ] `adb logcat` shows no QML errors
- [ ] `HANDOFF.md` is written, including exact build and install commands

If no phone is connected, give me the exact steps to run and mark results `BUILT ONLY`.
