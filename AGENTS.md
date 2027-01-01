# SmartHomeHouse: rules for AI agents

## Project
SmartHomeHouse is a C++17 / Qt 6.11.2 / Qt Quick + Qt Quick 3D smart-home "digital twin".
It is a university course assignment, due 2027-01-10. The desktop (Windows) app is finished.
The current task is an Android app built from the same repository.

| Path | Content |
| --- | --- |
| `core/` | Domain logic: devices, rooms, scenes, logs. Static library `smarthome_core`, Qt Core only |
| `controllers/` | `SmartHomeController`, the bridge between QML and core |
| `persistence/` | Save and load |
| `app/` | Desktop startup and windows, plus audio (`app/audio`) and sky effects (`app/sky`) |
| `qml/` | Desktop UI, theme, shared components, `house.js` (default house geometry) |
| `resources/` | Fonts, icons, sounds |
| `mobile/` | NEW. All Android-specific code goes here |
| `mobile-docs/` | Task files, `PARITY_CHECKLIST.md`, `HANDOFF.md` |

## Product decisions (already made, do not reopen)
- A separate Android app with its own package and data. No data sharing with desktop for now.
- Default house only. NO house customization: no "+" button, no My Houses dialog, no 3D editor,
  no custom-house rendering, no house import/export.
- Keep every function of the desktop control panel, including the existing add, delete and
  modify controls for rooms and devices. Do not invent features the desktop lacks.
- Same design style as desktop, including the startup animation.
- Interaction is redesigned for a portrait touch screen.
- All user-facing text stays in Simplified Chinese, copied exactly from the desktop code.

## Hard rules
1. The code is the source of truth. If a document or checklist disagrees with the code,
   follow the code and tell me. Parts of the README are outdated.
2. Desktop behavior must not change. Leave `core/`, `controllers/`, `persistence/`, `app/` and
   `qml/` as they are unless a change is necessary. When it is, make the smallest additive
   change that keeps the desktop default (for example `Qt.platform.os === "android"`)
   and list it in the handoff.
3. No broad refactoring, renaming or reformatting. No new third-party dependencies.
4. Do only the current step. If you notice work for another step, write it in the handoff.
5. Never say something works unless you ran it. Label every result as
   `VERIFIED ON PHONE`, `BUILT ONLY` or `NOT VERIFIED`.
6. Do not delete, skip or weaken tests to make them pass.
7. After touching shared files or CMake, build BOTH desktop and Android and run the existing
   tests. If you cannot, say exactly what I need to run.
8. I handle Git commits. Do not push, reset, clean, discard changes or rewrite history.
9. If requirements conflict, or a fix needs a large change outside the current step,
   stop and ask me.

## Build environment
- Windows host. Qt 6.11.2 with the Android arm64-v8a kit (Qt Quick 3D and Qt Multimedia
  must be installed for Android too).
- Android SDK 36, NDK 27.2.12479018. Check that the JDK is version 21.
- The `x64-*` presets in `CMakePresets.json` point to the MSVC Qt. Never use them for Android.

## Android rules that apply to every step
- Android 16 draws apps edge to edge. Keep controls inside Qt's `SafeArea` margins.
- Android 16 can stop delivering the Back key to Qt. Test Back on the phone. If Back leaves the
  app when it should close something, set `android:enableOnBackInvokedCallback="false"`
  on the activity in the manifest and test again.
- Touch targets are at least 48 dp. Nothing may depend on hover.
- Do not rely on the current working directory. App files live in
  `QStandardPaths::AppDataLocation`.
- Looping sounds and animations stop when the app leaves the foreground.

## Handoff (required at the end of every step)
Read `mobile-docs/HANDOFF.md` before starting (create it if missing). When you finish, or
when you stop early, APPEND:

    ## Step N - <model> - <date>
    Done:
    Files added:
    Files changed (mark shared/desktop files with *):
    How to build and run:
    VERIFIED ON PHONE:
    BUILT ONLY / NOT VERIFIED:
    Known bugs and unfinished work:
    Conventions the next agent must follow:

Reply to me in English.
