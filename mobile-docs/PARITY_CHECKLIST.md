# Parity checklist: desktop control panel -> Android

The desktop code is the source of truth. If something here is wrong or missing, follow the
code, fix this list and say so.

## Current status (end of Step 5)

All implemented items are marked `[~] BUILT ONLY`. They were built and the recorded flows
were exercised on the API 36 x86_64 host-GPU emulator at the end of Steps 3–5; see
`HANDOFF.md` for the evidence. No physical phone was available, so nothing is marked
`[x] VERIFIED ON PHONE`.

Audible sound output, hardware cutouts/safe areas, true two-finger gestures, phone frame
rate, OEM launcher behavior, door-lock hold timing and curtain drag still need hardware
validation. The release APK is debug-keystore signed and is for testing only.

Verification legend: `[~] BUILT ONLY` (implemented and built; emulator checks do not count
as phone verification), `[x] VERIFIED ON PHONE`, or `[ ]` (not implemented/not checked).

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
- [~] Tips (rewritten for touch), 重播启动动画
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
