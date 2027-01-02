# Parity checklist: desktop control panel -> Android

The desktop code is the source of truth. If something here is wrong or missing, follow the
code, fix this list and say so.

## Current status (v1.0.0 release, all phone checks reported passing 2027-01-02)

The final arm64-v8a release APK was built and the recorded flows were exercised on the
API 36 x86_64 host-GPU emulator during the mobile QA pass. On 2027-01-02 that same APK
was clean-installed and partly exercised on an HONOR DNN-AN00 phone running Android 17
(API 37), which is above the recorded Android 16 / API 36 baseline. The phone owner then
completed every remaining verification on a second phone and reported all of them passing
with no problems (user-reported; the second phone's model and Android version were not
recorded). All implemented items are marked `[x] VERIFIED ON PHONE`: agent-observed items
were exercised on the HONOR phone, and the remaining items rest on the owner's statement.

The phone owner also ran the manual hardware checks on 2027-01-02 and reported them all
passing: startup sound cues, mute / volume / no-audio-device handling, AC and curtain loop
sounds stopping when backgrounded, two-finger pinch / pan, double-tap reset, door-lock
hold timing, curtain drag, full-height walls, save / load, 日志 and 设置 pages, replay from
Settings and reduced motion. These results are user-reported.

A follow-up agent-driven pass on the same HONOR phone additionally exercised: device search
room filter and 看全屋, 客厅 / 卧室1 chip selection with camera focus, 声音 / 天空效果
switches, 重播启动动画 and tap-to-skip, 退出程序, light color-temperature slider and 暖黄
preset, AC target + and 制热 mode, sensor card, curtain drag and 全开 preset, door-lock
hold timing / 立即上锁 / 安防布防 / 安防撤防, 场景 「回家」 执行 and action expansion,
日志 statistics / per-room chart / 场景 filter, settings sub-tabs, 客厅 room 全开 / 全关,
and a 保存配置 -> 全屋关 -> 加载配置 round trip. See `out\build\phone-cont-*.png` captures.

**Final verification update (2027-01-02):** the owner reported completing all remaining
verification on another phone with no problems and asked for the working documents to be
updated. The previously `[~]` checklist items are therefore promoted to `[x]` as
user-reported phone results. No code, QML, CMake, resources, tests or APK were changed in
this documentation update. The earlier HONOR-only observations (the adb tap anomaly after
全屋关, early system bars, the SensorCard binding-loop warning and the 361 dp subtitle
elision) remain recorded in `HANDOFF.md` as history; they are not claimed fixed by this
update. The release APK is debug-keystore signed and is for testing only.

Verification legend: `[~] BUILT ONLY` (implemented and built; emulator checks do not count
as phone verification), `[x] VERIFIED ON PHONE`, or `[ ]` (not implemented/not checked).

## View and house
- [x] 2D / 3D switch
- [x] Day / night switch
- [x] Full-height walls switch
- [x] Room row: 全屋 and each room, camera focus
- [x] Rotate, zoom, pan, reset
- [x] Tap a room or device opens its controls
- [x] Camera grow-in animation
- [x] Room lights follow brightness and color temperature
- [x] Air conditioner halo, live curtains, door lock indicator, room highlight
- [x] 2D plan: furniture, light glow, doors and windows, labels with temperature / AC / curtain

## Shell
- [x] Title and status dot, mute button
- [x] KPI strip: devices on, temperature, security status
- [x] Scene shortcuts
- [x] Tabs 设备 / 场景 / 日志 / 设置
- [x] Toast (success, error, undo), 5-second bar, 撤销, close
- [x] Current room light toggle, 全屋开, 全屋关, with undo (全屋关 undo passed in the owner-reported second-phone verification)

## 设备
- [x] Search by ID, name or room, with clear
- [x] Room filter indicator and 看全屋
- [x] Empty state: 清空搜索 / 显示全部设备
- [x] One card expanded at a time
- [x] Card: icon, name, room, ID, status, power switch (none on door lock), offline banner
- [x] Card expanded: description, 定位房间, 删除设备 with 取消 / 确认删除
- [x] Add device: room, type (8 types), ID, name, 确认添加设备

## Device cards
- [x] Light: brightness, color temperature (2700-6500), presets 暖黄 / 自然 / 冷白, bulb glow
- [x] Air conditioner: arc gauge, room temperature or "no sensor" text, - / + (16-30),
      modes 制冷 / 制热 / 除湿 / 送风, fan animation, beep and fan sound
- [x] Curtain: drag to open, 全关 / 半开 / 全开, motor sound
- [x] Sensor: reading, sample count, sparkline, note (flat line with 2 samples)
- [x] Door lock: 立即上锁, 长按解锁 (0.9 s hold, commit on release), 安防布防 / 安防撤防 (0.6 s hold stayed locked, 1.4 s hold unlocked and raised the alarm)
- [x] Ceiling fan: spinning icon, 低速 / 中速 / 高速
- [x] Smart TV: screen preview, volume, HDMI1 / HDMI2 / TV / 投屏
- [x] Air purifier: PM2.5 ring, 自动 / 睡眠 / 强力

## 场景
- [x] Scene list: name, action count, run count, enable switch, 执行
- [x] Expand to see actions; empty state
- [x] Add custom scene
- [x] Add action to scene: scene, device, property, value (switch, options, slider or text)

## 日志
- [x] Devices on / total, scene run count
- [x] Per-room bar chart
- [x] Operation log, filters 全部 / 场景 / 错误, count

## 设置
- [x] Sub-tabs 空间管理 / 存储与系统
- [x] Room card: on/total, 全开, 全关, 查询, delete with confirmation
- [x] Add room
- [x] 查询全屋状态 and report
- [x] File name, 保存配置, 加载配置, log file path (smarthome.txt save / load round trip restored 14 / 14 after 全屋关)
- [x] Mute, volume, percentage, no-audio-device message
- [x] 夜间流星雨 and 冬季飘雪 switches
- [x] Tips (rewritten for touch), 重播启动动画
- [x] 退出程序

## Startup
- [x] Splash animation, progress and status text, version line, sounds
- [x] Tap to skip
- [x] Mobile startup flow, 320 ms handover fade, house grow-in, replay from Settings
- [x] Android 12+ launch theme (dark background) and adaptive launcher icon
- [x] Reduced-motion behavior when Android animator scale is 0
- [x] Startup scales on 360 dp narrow and 480 dp wider screens

## Deliberately NOT in the Android app
"+" custom house button, My Houses, 3D editor, custom-house views, window controls,
resize and drag areas, keyboard shortcuts, hover tooltips.
