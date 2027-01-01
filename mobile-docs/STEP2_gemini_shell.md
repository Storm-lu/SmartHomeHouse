# Step 2 (Gemini): mobile shell, gestures and one reference card

You are the lead UI engineer. The attached screenshots show the finished desktop app.
The phone app must look like the same product but must be designed for a phone, not be a
shrunken desktop window. Use Qt Quick / QML. Do not rewrite anything in Kotlin.

## Read first
`AGENTS.md`, `mobile-docs/HANDOFF.md`, `qml/Main.qml`, `qml/ControlPanel.qml`, the theme
files, `qml/components/`, and the code from step 1 in `mobile/`.

## Before editing
Give me an implementation plan with a component tree and wait for approval.

## Layout (portrait, reference width 360 dp)

    +------------------------------+
    | status bar (safe area)       |
    |                     [2D/3D]  |  floating buttons
    |        3D / 2D house [Night] |
    |                      [Wall]  |
    +------------ ===== -----------+  drag handle
    | SmartHome 驾驶舱      [mute] |
    | 9/14    24.5°C    安全       |  KPI strip
    | 回家  离家  睡眠  观影       |  scene chips
    | 全屋 客厅 主卧 卧室1 ...  -> |  ONE scrolling room row
    | tab content                  |
    | [room light] [全屋开] [全屋关]|
    +------------------------------+
    | 设备    场景    日志    设置 |  bottom navigation
    +------------------------------+

## Bottom sheet
- Three positions: collapsed (header, KPIs, scene chips), half (about half the screen) and
  full (up to the status bar).
- Drag by handle or header only. Lists inside scroll in half and full. Snapping uses finger
  velocity. Animation timing comes from `Theme`.
- It replaces the desktop drawer, so there is no drawer close button.
- Desktop has two room rows (under the 3D view and in the panel). Mobile has ONE, built from
  `homeBackend` rooms. Tapping a room filters devices and moves the camera if that room
  exists in `house.js`. Rooms added at runtime have no 3D geometry: filter only.

## 3D and 2D
- Gestures: one finger rotates (keep the desktop pitch limits), pinch zooms, two fingers
  pan, double-tap resets, tap on a room or device picks it, opens the sheet to half and
  shows it. A drag must never count as a tap.
- When the sheet is at half, shift the view so the whole house stays visible above it.
- `mobile/qml/scene/HousePlan2D.qml`: copy the desktop 2D plan drawing. Add touch pan,
  pinch zoom and tap-to-select.
- Top floating buttons: 2D/3D, day/night, full walls.
- Sky effects: meteor shower behind the house, snowfall on top, both driven by
  `SkySettings`. Use a passive touch handler for the snow breeze so it does not steal gestures.

## Behavior to port from `ControlPanel.qml` (copy the logic, do not edit that file)
- Quick actions, 5-second undo, toast with countdown bar and 撤销.
- Sound cues, including the scene-to-sound mapping.
- Synchronizing looping sounds with device state after backend changes.

## System behavior
- Back closes, in this order: dialog or popup, open card or form, sheet full -> half ->
  collapsed, then leaves the app. Follow the Android 16 rule in `AGENTS.md`.
- Safe areas and the on-screen keyboard must not cover controls.
- When the app is not active, stop the looping sounds and pause sky and halo animations.

## Reference device card
Make ONLY the light card work inside the sheet, reusing the shared card factory.
- Check it at 360 dp. Brightness and color temperature sliders must not fight with list
  scrolling or the sheet.
- For 48 dp targets, prefer one platform-conditional change to `Theme.hitTarget`
  (desktop stays at its current value).
This card is the pattern that another model will copy for seven more, so keep it clean.

Other tabs show a labelled placeholder. Do not build them.

## Work in milestones, and stop after each one
- M1: bottom sheet, navigation, room row
- M2: gestures, camera framing, 2D plan, sky
- M3: light card, quick actions, toast and undo, lifecycle
After each milestone: build, run on the phone, save screenshots, report, and wait for my OK.

## Done when
- [ ] Each milestone is approved on the phone
- [ ] Desktop still builds and behaves as before
- [ ] `HANDOFF.md` documents component names, how a tab page plugs into the sheet, spacing
      values, how to show a toast and a confirmation, and how to add a card
