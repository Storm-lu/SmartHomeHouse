# Step 4 (Gemini): startup animation and visual polish

I will attach desktop screenshots, current phone screenshots, and a recording or frames of
the desktop startup animation. Ask me for any that are missing.

## Read first
`AGENTS.md`, `mobile-docs/HANDOFF.md`, `qml/Splash.qml`, the desktop startup controller in
`app/`, and the theme files.

## 1. Splash
- Recompose it for portrait as an overlay inside `MobileMain.qml`, not a second window.
- Keep the same storyboard, order, timing and blueprint drawing. Scale the drawing; do not
  replace it with a generic spinner.
- Tap to skip. Status text reflects real startup stages. Keep the version line and
  progress bar.
- Keep the two sound cues at the same moments as desktop.
- Provide a small mobile startup object with the same property and method names the desktop
  splash uses, so the logic carries over.
- The house grow-in animation starts as the splash fades. 重播启动动画 in settings replays it.

## 2. Launch screen and icon
- The Android launch screen uses the splash's dark background so there is no white flash.
  Check it on Android 12 or later.
- Create launcher icons from the app icon in `resources/icons/`.

## 3. Polish
Compare each screen side by side with desktop, in day and night mode:
colors, corner radii, glass surfaces, type sizes and weights, icon alignment, spacing,
press feedback, transition timing, safe areas, clipped or wrapped Chinese text.
Check a narrow (360 dp) and a wider screen if possible; say which you checked.

## Limits
Fix visual problems only. Do not change behavior. List any functional bug in the handoff
for step 5. Keep animations smooth on the phone; if an effect costs frames, simplify it and
tell me.

## Done when
- [ ] Splash, skip and replay work on the phone
- [ ] No white flash at launch
- [ ] Before and after screenshots for every screen you changed
- [ ] `HANDOFF.md` is updated
