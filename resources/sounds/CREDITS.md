# 音效素材来源与许可

`resources/sounds/` 中的 28 个 WAV 全部由 **CC0 1.0（公有领域贡献）** 的真实录音或作者发布的音效素材剪辑而成，不包含程序合成的振荡器音色，也未使用需署名的付费/限制许可素材。素材来源记录如下；署名不是 CC0 的强制要求，这里保留作者与链接以便追溯与复核。

- 统一规格：单声道、44.1 kHz、16-bit PCM WAV，峰值归一化至约 −6 dBFS；按 UI / 设备 / 场景分类存放，并作为 Qt 资源 `:/sounds/...` 内嵌进可执行文件。
- 处理手段仅包括裁剪、淡入淡出、峰值归一化、等功率循环交叉淡化、低通滤波以及多段素材叠加；未使用语音合成或生成式音频。
- 运行逻辑见 `app/audio/SoundManager.h` / `SoundManager.cpp`。初始分类音量：UI 0.30、设备 0.50、场景与错误 0.60（亮度滑块刻度 0.50），最终乘以用户主音量；静音会立即停止所有正在播放的单次音与循环音。

## Kenney · Interface Sounds 1.0

- 作者/发行：Kenney（[www.kenney.nl](https://www.kenney.nl/)）
- 页面：<https://kenney.nl/assets/interface-sounds>
- 许可：Creative Commons Zero, CC0 1.0 — <https://creativecommons.org/publicdomain/zero/1.0/>
- 包内 `License.txt`：Interface Sounds 1.0，创建日期 2020-02-11；允许个人、教育与商业项目使用。

| 项目内文件 | 原始文件 | 处理 |
| --- | --- | --- |
| `ui/click_1.wav` | `click_002.ogg` | 0.3 ms 淡入、2 ms 淡出、峰值归一化 |
| `ui/click_2.wav` | `click_003.ogg` | 同上 |
| `ui/click_3.wav` | `click_005.ogg` | 同上 |
| `ui/tab_switch.wav` | `tick_001.ogg` | 短淡入淡出、峰值归一化 |
| `ui/slider_tick.wav` | `tick_002.ogg` | 短淡入淡出、峰值归一化 |
| `ui/editor_undo.wav` | `tick_001.ogg` | 反向播放、短淡入淡出、峰值归一化 |
| `ui/editor_place.wav` | `drop_002.ogg` | 取前 0.13 s，淡出、峰值归一化 |
| `ui/drawer_open.wav` | `open_001.ogg` | 短淡入淡出、峰值归一化 |
| `ui/drawer_close.wav` | `close_001.ogg` | 短淡入淡出、峰值归一化 |
| `ui/scene_on.wav` | `toggle_001.ogg` | 短淡入淡出、峰值归一化 |
| `ui/scene_off.wav` | `toggle_002.ogg` | 短淡入淡出、峰值归一化 |
| `ui/success.wav` | `confirmation_001.ogg` | 18 ms 淡出、峰值归一化 |
| `ui/error.wav` | `error_005.ogg` | 取前 0.28 s，55 ms 淡出、峰值归一化 |

## Freesound（均为 CC0）

以下素材通过 Freesound 页面提供的 MP3 预览下载，许可栏均为 **Creative Commons 0**。表中“处理”列描述从原始录音到项目内 WAV 的改动。

| 项目内文件 | 原始素材（Freesound） | 作者 | 处理 |
| --- | --- | --- | --- |
| `ui/view_switch.wav` | [whoosh low · #830856](https://freesound.org/s/830856/) | MeanRaccoon | 取前 0.29 s 的低频气声过渡，淡入淡出、归一化 |
| `device/light_on.wav` | [Light Switch on · #788643](https://freesound.org/s/788643/) | Philip_Berger | 截取 0.085–0.205 s 开关拨动声，淡入淡出、归一化 |
| `device/light_off.wav` | [Light Switch Turn Off Sound · #440499](https://freesound.org/s/440499/) | ChrisTutorials | 截取 0.120–0.265 s 开关声，淡入淡出、归一化 |
| `device/ac_beep.wav` | [AC button press 1.flac · #189984](https://freesound.org/s/189984/) | raygrote | 截取 0.245–0.565 s 按键机械声与提示音，淡入淡出、归一化 |
| `device/ac_fan.wav` | [Air Conditioner Fan Hum.wav · #515859](https://freesound.org/s/515859/) | LilMati | 在 6.0 s 处取 2.75 s 稳态风声，0.25 s 等功率交叉淡化形成无缝循环 |
| `device/curtain_motor.wav` | [Motorized blinds opening — ORTF version · #865270](https://freesound.org/s/865270/) | Vogyik | 在 5.3 s 处取 2.2 s 稳态电机段，0.20 s 等功率交叉淡化形成无缝循环，归一化 |
| `device/door_lock.wav` | [Light Metal Deadbolt Lock Unlock · #873133](https://freesound.org/s/873133/) | loganzsound | 取第一次机械事件 0.195–0.415 s，淡入淡出、归一化 |
| `device/door_unlock.wav` | [Light Metal Deadbolt Lock Unlock · #873133](https://freesound.org/s/873133/) | loganzsound | 取第二次机械事件 0.790–1.115 s，淡入淡出、归一化 |
| `device/keypad_arm.wav` | [Keypad · #840450](https://freesound.org/s/840450/) | Ultra-Edward | 截取 0.285–1.175 s 的三声键盘蜂鸣，淡入淡出、归一化 |
| `device/keypad_disarm.wav` | [Access Granted Beep · #883504](https://freesound.org/s/883504/) | Qvantor | 截取 0–0.875 s 的确认蜂鸣，淡入淡出、归一化 |
| `device/relay.wav` | [relay1.wav · #876593](https://freesound.org/s/876593/) | Mihacappy | 短淡入淡出、峰值归一化 |
| `scene/scene_home.wav` | [Announcement Chime · #879805](https://freesound.org/s/879805/) | Qvantor | 截取开头 0.82 s 的上行两音（C5→E5）公告钟声，0.22 s 淡出、归一化 |
| `scene/scene_away.wav` | [Airplane Cabin Chime · #879806](https://freesound.org/s/879806/) | Qvantor | 截取开头 0.98 s 的下降两音舱内钟声，0.88 s 处叠加同包 `#873133` 的锁舌落位声，总长 1.10 s |
| `scene/scene_sleep.wav` | [Celesta Chime Descending · #879801](https://freesound.org/s/879801/) | Qvantor | 截取 1.42 s 的钢片琴下行琶音，长淡出收束、归一化 |
| `scene/scene_movie.wav` | [Movie Short Swell · #218354](https://freesound.org/s/218354/) | jordivburgel | 900 Hz 低通、截取 0.10–1.44 s，0.18 s 淡入 / 0.48 s 淡出形成轻柔低频过渡、归一化 |

> `scene/scene_away.wav` 同时包含 `#879806`（Qvantor）与 `#873133`（loganzsound）两段 CC0 录音，二者均在上表列出。
