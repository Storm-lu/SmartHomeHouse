# Step 5 (DeepSeek): parity audit, bug fixes, release

Act as a skeptical tester. Do not trust earlier handoff claims; check them.

## Read first
`AGENTS.md`, all of `mobile-docs/HANDOFF.md`, `mobile-docs/PARITY_CHECKLIST.md`.

## 1. Audit
Compare the desktop code with the mobile code item by item, then test on the phone.
Also search the desktop control panel for functions missing from the checklist.
Report a table: item | pass / fail / not tested | evidence.
Show me this table BEFORE fixing anything.

## 2. Stress and edge cases
- Back from every screen, dialog and sheet position
- Background and return (no sound may keep playing), force-stop and relaunch
- Rapid repeated toggling; scene run followed by undo
- Delete all devices in a room, then all rooms (empty states, no crash)
- Add a duplicate or empty device ID; load a missing and a damaged file
- On-screen keyboard open while switching tabs
- Ten minutes of use: watch for slowdown, growing memory or heat

## 3. Fix
One small change per bug. Rebuild and retest each. No refactoring. Ask before any change to
`core/`, `controllers/` or desktop QML.

## 4. Release
- Run the desktop tests and build the desktop app one last time.
- Build an installable APK and give its path. A debug APK is fine for a course submission
  unless I say otherwise. If you build a release APK, never put a keystore or password in
  the repository.
- Write `mobile-docs/ANDROID_BUILD.md`: requirements, build and install steps, known limits.
  Do NOT edit `README.md`; I will do that myself.

## Done when
- [ ] No open failures, or each one is listed with a reason
- [ ] Untested items are clearly marked
- [ ] Desktop still works
- [ ] APK installs from a clean state (uninstall first)
