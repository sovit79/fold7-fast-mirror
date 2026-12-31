![banner](docs/images/banner.png)

[한국어](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Español](README.es.md)

# fold7-fast-mirror

在 Windows 上以 60fps 镜像折叠屏手机（Galaxy Z Fold7，Android 17）并用鼠标键盘操作的 scrcpy 启动器。
用 scrcpy 默认值会出现**黑屏**、**无法输入韩文**、**用一会儿就变慢**。本仓库只保留实机验证过的最终配置（`fold7-mirror.vbs`）和运行时每 60 秒清理手机后台缓存的看门狗（`watchdog.ps1`）。

```
桌面\Phone Mirror.lnk   <- 双击
%USERPROFILE%\.fold7\fold7-mirror.vbs
  1) adb connect <局域网 IP>:5555（失败则回退到 Tailscale IP）
  2) adb -s <serial> shell am kill-all
  3) scrcpy -s <serial> --display-id=0 --no-audio --max-size=1440 --max-fps=60 --video-bit-rate=4M --keyboard=uhid --stay-awake
  4) watchdog.ps1（每 60 秒 am kill-all，scrcpy 退出时一并退出）
```

## 安装

前提：Windows 11、[scrcpy](https://github.com/Genymobile/scrcpy)（winget `Genymobile.scrcpy`，验证 v5.0.1）、adb（`Google.PlatformTools`，37.0.3）、手机已开启无线调试（TCP 5555）。

```powershell
git clone https://github.com/sovit79/fold7-fast-mirror C:\src\fold7-fast-mirror
cd C:\src\fold7-fast-mirror
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Serial 192.168.0.42:5555 -FallbackSerial 100.64.0.7:5555 -WindowTitle "Galaxy Z Fold7"
```

安装脚本会查找 adb/scrcpy，把 `fold7-mirror.vbs` 和 `watchdog.ps1` 写入 `%USERPROFILE%\.fold7\`，并在**真实桌面**（`[Environment]::GetFolderPath('Desktop')`，兼容 OneDrive 重定向）创建 `.lnk`。验证：`powershell -ExecutionPolicy Bypass -File .\scripts\verify.ps1 -Serial <serial>`。

## 手机准备（一次）

1. 连点版本号 7 次开启开发者选项 → 开启 USB 调试 → USB 连接并允许。
2. PC 执行 `adb tcpip 5555` 后拔线。手机 IP：`adb shell ip -4 addr show wlan0`。重启后 TCP 模式会失效，重新执行即可。

## 最终设置与依据

| 选项 | 值 | 理由（实测） |
|---|---|---|
| `--display-id=0` | 外屏 1080×2520 | 不加时 scrcpy 5.0.1 会创建名为 `scrcpy` 的虚拟显示器（display 6）**黑屏**。`--list-displays` 只列出开启的 0 号屏。 |
| `--no-audio` | 关 | 不使用音频时不传输。 |
| `--max-size=1440` | 宽→617px | 窗口约 417px 宽，画质不变，编解码量降到 1/3。 |
| `--max-fps=60` | 60 | 稳定 59–61fps、0 丢帧。120 上限实测 65–73fps 且有 1–6 丢帧，未采用。 |
| `--video-bit-rate=4M` | 4Mbps | LAN（ping 4ms，adb RTT ~50ms）足够；8M 无感知差异。 |
| `--keyboard=uhid` | 模拟实体键盘 | 默认 `sdk` 只注入 ASCII，**韩文丢失**。uhid 让手机把 `scrcpy` 识别为实体键盘，由三星输入法组合韩文。 |
| `am kill-all` + 60 秒看门狗 | | 内存 10.7/11GB、swap 7GB、线程 1.3 万时 fps 掉到 30–47，`am kill-all` 后恢复 60 → 运行期间每 60 秒重复。 |
| `--print-fps` → `scrcpy.log` | | 留下 fps 证据。 |

## 验证 — 只以产物判定

| 主张 | 通过条件 | 观察（2026-12-31~2027-01-01，Windows 11 · Android 17 · scrcpy 5.0.1） |
|---|---|---|
| LAN adb 连接 | `adb devices` 为 `device` | `192.168.0.42:5555 device product:q7qksx model:SM_F966N` ✓ |
| 显示 Fold7 画面 | scrcpy 窗口截图有手机 UI | PrintWindow 截图显示 Cue 聊天与通知栏 ✓ |
| 保持 60fps | `--print-fps` 日志 | 通知栏动画期间 59–61fps，0 丢帧 ✓ |
| 韩文键盘 | `dumpsys input` 有 uhid 设备 | `15: scrcpy  Classes: KEYBOARD | ALPHAKEY  SysfsDevicePath: /sys/devices/virtual/misc/uhid/…` ✓ |
| 清理内存效果 | kill-all 前后 fps | 30–47 → 60 ✓ |
| 120fps 上限 | fps 是否提升 | 65–73fps 且有丢帧 → 不采用 |
| h265 | fps 保持 | 崩到 0–20fps → 放弃 |
| 桌面图标 | 真实 Desktop 路径有 .lnk | `E:\OneDrive\바탕 화면\Galaxy Z Fold7.lnk` 创建并双击启动 ✓ |

## 陷阱

1. 折叠屏黑屏不是参数问题——是未加 `--display-id` 时生成的虚拟显示器；先用 `scrcpy --list-displays` 查 id。
2. 默认 `sdk` 键盘不支持韩文——加 `--keyboard=uhid`；备选：PC 复制后 scrcpy 窗口 `Ctrl+V`。
3. 变慢是手机内存压力——降分辨率/码率无效，`am kill-all` 有效。
4. 桌面可能被 OneDrive 重定向——用 `[Environment]::GetFolderPath('Desktop')`。
5. 含韩文的 `.ps1` 必须带 UTF-8 BOM；本仓库脚本为纯 ASCII。
6. 验证 scrcpy 窗口用 `PrintWindow(hwnd, hdc, 2)`，整屏 `CopyFromScreen` 会拍到黑。
7. `WScript.Shell.Run` 中 `cmd /c "带引号路径"` 会静默失败——路径无空格时不要加引号。
8. 静态画面 scrcpy 报 0 fps 属正常，要在动画播放时测。

## 相关仓库

📝 背景文章（韩文）: [sovit79.tistory.com/301](https://sovit79.tistory.com/301?utm_source=github&utm_medium=organic&utm_campaign=tistory-hub&utm_content=readme_fold7_fast_mirror_v1)

[ditto-winv](https://github.com/sovit79/ditto-winv) · [gridtile](https://github.com/sovit79/gridtile) · [session-tracker](https://github.com/sovit79/session-tracker) · [omnipad-gyro-steering](https://github.com/sovit79/omnipad-gyro-steering)

## 许可证

MIT。本仓库只收录在一台 PC 上验证过的流程，仓库中不含任何令牌。

---

## ☕ 赞助 (Solana)

```
7ezFFRe8fvEPPFySXcgUZoh9sHWN7De7gDCEVceVgDGm
```

SOL、USDC、USDT 均使用此地址（SPL 网络）。**通过其他网络转账无法追回**，要求其他地址的都是骗子。付费应用以商店购买为最佳支持，其次是加密货币。
