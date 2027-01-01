# Parity checklist: desktop control panel -> Android

The desktop code is the source of truth. If something here is wrong or missing, follow the
code, fix this list and say so. Mark each item `[x] VERIFIED ON PHONE`, `[~] BUILT ONLY`,
or leave `[ ]`.

Step 3 status note (2027-01-01): the entries in 设备, Device cards, 场景, 日志 and 设置 were
implemented and built for Android; the subset exercised on the x86_64 API 36 emulator is
listed in `HANDOFF.md`. None of them was verified on a physical phone, so they are marked
`[~] BUILT ONLY`. Entries in other sections are left for the step that owns them.

Step 4 status note (2027-01-01): the startup overlay, handover/grow-in, replay, reduced
motion, launch theme and adaptive icon were exercised on the host-GPU API 36 x86_64
emulator and are marked `[~] BUILT ONLY`; no physical phone was available.

Step 5 status note (2027-01-01): all implemented parity items are now marked `[~] BUILT ONLY`.
The Step-5 audit, stress tests, fixes and exact evidence are recorded in `HANDOFF.md`.
No physical phone was available, so nothing is marked `[x] VERIFIED ON PHONE`; audible
sound output, real cutouts, real multi-touch, phone FPS and OEM launcher behavior still
need hardware validation.

## View and house
- [~] 2D / 3D switch
- [~] Day / night switch
- [~] Full-height walls switch
- [~] Room row: 全屋 and each room, camera focus
- [~] Rotate, zoom, pan, reset
- [~] Tap a room or device opens its controls
- [~] Camera grow-in animation
- [~] Room lights follow brightness and color temperature
- [~] Air conditioner halo, live curtains, door lock indicator, room highlight
- [~] 2D plan: furniture, light glow, doors and windows, labels with temperature / AC / curtain

## Shell
- [~] Title and status dot, mute button
- [~] KPI strip: devices on, temperature, security status
- [~] Scene shortcuts
- [~] Tabs 设备 / 场景 / 日志 / 设置
- [~] Toast (success, error, undo), 5-second bar, 撤销, close
- [~] Current room light toggle, 全屋开, 全屋关, with undo

## 设备
- [~] Search by ID, name or room, with clear
- [~] Room filter indicator and 看全屋
- [~] Empty state: 清空搜索 / 显示全部设备
- [~] One card expanded at a time
- [~] Card: icon, name, room, ID, status, power switch (none on door lock), offline banner
- [~] Card expanded: description, 定位房间, 删除设备 with 取消 / 确认删除
- [~] Add device: room, type (8 types), ID, name, 确认添加设备

## Device cards
- [~] Light: brightness, color temperature (2700-6500), presets 暖黄 / 自然 / 冷白, bulb glow
- [~] Air conditioner: arc gauge, room temperature or "no sensor" text, - / + (16-30),
      modes 制冷 / 制热 / 除湿 / 送风, fan animation, beep and fan sound
- [~] Curtain: drag to open, 全关 / 半开 / 全开, motor sound
- [~] Sensor: reading, sample count, sparkline, note
- [~] Door lock: 立即上锁, 长按解锁 (0.9 s hold, commit on release), 安防布防 / 安防撤防
- [~] Ceiling fan: spinning icon, 低 / 中 / 高
- [~] Smart TV: screen preview, volume, HDMI1 / HDMI2 / TV / 投屏
- [~] Air purifier: PM2.5 ring, 自动 / 睡眠 / 强力

## 场景
- [~] Scene list: name, action count, run count, enable switch, 执行
- [~] Expand to see actions; empty state
- [~] Add custom scene
- [~] Add action to scene: scene, device, property, value (switch, options, slider or text)

## 日志
- [~] Devices on / total, scene run count
- [~] Per-room bar chart
- [~] Operation log, filters 全部 / 场景 / 错误, count

## 设置
- [~] Sub-tabs 空间管理 / 存储与系统
- [~] Room card: on/total, 全开, 全关, 查询, delete with confirmation
- [~] Add room
- [~] 查询全屋状态 and report
- [~] File name, 保存配置, 加载配置, log file path
- [~] Mute, volume, percentage, no-audio-device message
- [~] 夜间流星雨 and 冬季飘雪 switches
- [~] Tips (rewritten for touch), 重播启动动画 (button + hook; overlay belongs to Step 4)
- [~] 退出程序

## Startup
- [~] Splash animation, progress and status text, version line, tap to skip, sounds
  (emulator-verified on host GPU; sound cues not audibly verified with `-no-audio`)
- [~] Mobile startup flow, 320 ms handover fade, house grow-in, replay from Settings
- [~] Android 12+ launch theme (dark background) and adaptive launcher icon
- [~] Reduced-motion behavior when Android animator scale is 0
- [~] Startup scales on 360 dp narrow and 480 dp wider screens

## Deliberately NOT in the Android app
"+" custom house button, My Houses, 3D editor, custom-house views, window controls,
resize and drag areas, keyboard shortcuts, hover tooltips.
