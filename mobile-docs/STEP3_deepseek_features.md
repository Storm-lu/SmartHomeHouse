# Step 3 (DeepSeek): all pages and device cards

## Goal
Every function in `mobile-docs/PARITY_CHECKLIST.md` sections 设备, Device cards, 场景, 日志
and 设置 works inside the mobile shell.

## Read first
`AGENTS.md`, `mobile-docs/HANDOFF.md`, `mobile-docs/PARITY_CHECKLIST.md`, the step 2 code in
`mobile/`, and the desktop pages, device cards and `ControlPanel.qml`.

## Rules for this step
- Follow the conventions step 2 wrote down. Do not restyle or restructure the shell, sheet,
  gestures or camera. If something there blocks you, report it and propose a minimal fix.
- Reuse a desktop QML file if it fits at 360 dp unchanged. Otherwise copy it into
  `mobile/qml/pages/` or `mobile/qml/components/` and adapt the copy.
- Keep the desktop's business logic, text, ranges, step sizes and sounds. Read them from the
  code, not from memory.

## Order (build and test on the phone after each)
1. 设备 page, including the add-device form
2. The seven remaining cards. To test fan, TV and purifier, add them with the form.
3. 场景 page
4. 日志 page
5. 设置 page: rooms, storage, audio, sky effects, tips, replay (leave a clear hook for
   step 4), quit

## Touch problems to check specifically
- Toggling a device near the bottom of the list must not make the list jump. The device
  model is rebuilt on every state change.
- The expanded card stays expanded after a state change.
- Door lock: keep the existing commit-on-release logic and read its code comment. Changing
  the lock while the button still holds the press crashes Qt Quick.
- Dragging the curtain does not scroll the list. Dragging a slider does not move the sheet.
- The keyboard does not hide the focused field.
- Delete actions always ask for confirmation.

## Storage
A relative file name such as the default `smarthome.txt` must resolve inside
`AppDataLocation`. Add a small mobile-only C++ helper for this; do not change persistence
code. Test: save, force-stop the app, reopen, load, and check the state is restored.

## Tips text
Replace keyboard shortcut tips (for example "Esc 收起控制面板") with short touch gesture
tips in Chinese.

## Done when
- [ ] Each listed checklist item has a status
- [ ] No QML errors or warnings from the new code in `adb logcat`
- [ ] Desktop still builds and tests pass
- [ ] `HANDOFF.md` is updated
