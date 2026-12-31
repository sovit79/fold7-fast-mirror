![banner](docs/images/banner.png)

[한국어](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Español](README.es.md)

# fold7-fast-mirror

A scrcpy launcher that mirrors a foldable phone (Galaxy Z Fold7, Android 17) on Windows at 60fps with mouse and keyboard control.
With scrcpy defaults you get a **black screen** on foldables, **no Korean input**, and **lag after a little use**. This repo keeps only the final configuration verified on real hardware (`fold7-mirror.vbs`) plus a watchdog (`watchdog.ps1`) that frees cached background apps every 60 seconds while scrcpy runs.

```
Desktop\Phone Mirror.lnk   <- double-click
        |
        v
%USERPROFILE%\.fold7\fold7-mirror.vbs
   1) adb connect  <LAN IP>:5555   (same Wi-Fi, falls back to the Tailscale IP)
   2) adb -s <serial> shell am kill-all
   3) scrcpy -s <serial> --display-id=0 --no-audio --max-size=1440 \
             --max-fps=60 --video-bit-rate=4M --keyboard=uhid --stay-awake
   4) watchdog.ps1 (am kill-all every 60s, exits with scrcpy)
```

## Install

Requirements: Windows 11, [scrcpy](https://github.com/Genymobile/scrcpy) (winget `Genymobile.scrcpy`, verified v5.0.1), adb (`Google.PlatformTools`, 37.0.3), wireless debugging enabled on the phone (TCP 5555).

```powershell
git clone https://github.com/sovit79/fold7-fast-mirror C:\src\fold7-fast-mirror
cd C:\src\fold7-fast-mirror
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Serial 192.168.0.42:5555 -FallbackSerial 100.64.0.7:5555 -WindowTitle "Galaxy Z Fold7"
```

- `-Serial`: the phone's LAN IP:5555 (same Wi-Fi), exactly as shown by `adb devices`.
- `-FallbackSerial`: second address used when LAN fails (Tailscale IP:5555, optional).
- `-WindowTitle`: window title and desktop shortcut name.
- `-NoShortcut`: skip the desktop icon.

What the installer does: locates adb/scrcpy, writes `fold7-mirror.vbs` and `watchdog.ps1` into `%USERPROFILE%\.fold7\`, and creates the `.lnk` on the **real desktop** (`[Environment]::GetFolderPath('Desktop')` — handles OneDrive redirection). Verify with `powershell -ExecutionPolicy Bypass -File .\scripts\verify.ps1 -Serial <serial>`.

## Phone setup (once)

1. Phone: tap Build number 7 times to enable Developer options.
2. Enable USB debugging, connect via USB, accept "Always allow" on the phone.
3. On the PC: `adb tcpip 5555`, then unplug. Phone IP: `adb shell ip -4 addr show wlan0`.
   - TCP mode is lost on reboot — reconnect USB only then, run `adb tcpip 5555` again.

## Final settings and why

| Option | Value | Reason (measured) |
|---|---|---|
| `--display-id=0` | cover screen 1080×2520 | Without it scrcpy 5.0.1 created a virtual display named `scrcpy` (display 6) showing **black**. `--list-displays` lists only the ON display (0). |
| `--no-audio` | off | No audio streaming overhead. |
| `--max-size=1440` | 1080→617px wide | Window is ~417px wide so quality is unchanged; encoder/decoder work drops to 1/3. |
| `--max-fps=60` | 60 | Steady 59–61fps, 0 skipped frames. A 120 cap gave 65–73fps with 1–6 skips — rejected. |
| `--video-bit-rate=4M` | 4Mbps | Plenty for LAN (ping 4ms, adb shell RTT ~50ms); 8M made no perceptible difference. |
| `--keyboard=uhid` | hardware keyboard emulation | Default `sdk` injects ASCII only, so **Hangul is dropped**. uhid makes the phone see `scrcpy` as a physical keyboard and Samsung Keyboard composes Hangul. |
| `am kill-all` + 60s watchdog | | With 10.7/11GB RAM used, 7GB swap and ~13k threads, fps fell to 30–47 and returned to 60 right after `am kill-all`. Cached apps refill while you use the phone, so it repeats every 60s. |
| `--print-fps` → `scrcpy.log` | | Keeps fps evidence in a file. |

## Verification — pass is judged only by artifacts

| Claim | Pass condition | Observed (2026-12-31~2027-01-01, Windows 11 · Android 17 · scrcpy 5.0.1) |
|---|---|---|
| LAN adb connect | `device` state in `adb devices` | `192.168.0.42:5555 device product:q7qksx model:SM_F966N` ✓ |
| Fold7 screen visible | phone UI in scrcpy window capture | PrintWindow capture showed the Cue chat screen and notification shade ✓ |
| 60fps maintained | `--print-fps` log | 59–61fps during shade animation, 0 frames skipped ✓ |
| Hangul keyboard | uhid device in `dumpsys input` | `15: scrcpy  Classes: KEYBOARD | ALPHAKEY  SysfsDevicePath: /sys/devices/virtual/misc/uhid/…` ✓ |
| Memory cleanup effect | fps before/after kill-all | 30–47 → 60 ✓ |
| 120fps cap | fps gain | 65–73fps with 1–6 skips → not adopted |
| h265 | fps kept | collapsed to 0–20fps → rejected |
| Desktop icon | .lnk in real Desktop path | `E:\OneDrive\바탕 화면\Galaxy Z Fold7.lnk` created and launching it started scrcpy ✓ |

## Pitfalls

1. **Black screen on foldables is not your flags.** scrcpy 5.0.1 without `--display-id` created a blank virtual display. Run `scrcpy --list-displays` and pass `--display-id=<id>`.
2. **No Hangul with the default `sdk` keyboard.** Add `--keyboard=uhid`; the phone's IME composes Hangul. Fallback: copy on the PC, then `Ctrl+V` in the scrcpy window (MOD+v).
3. **Lag is phone memory pressure, not settings.** RAM 96% used, 7GB swap, AP 51°C (Thermal Status 2) → encoder falls to 30–47fps regardless of resolution/bitrate. Run `am kill-all` periodically.
4. **The desktop may be redirected to OneDrive.** Create the `.lnk` at `[Environment]::GetFolderPath('Desktop')`, not `C:\Users\<name>\Desktop`.
5. **A `.ps1` containing Korean needs a UTF-8 BOM** (PowerShell 5.1 reads BOM-less files as ANSI). Scripts here are ASCII-only.
6. **`MainWindowTitle` can be empty for scrcpy.** Verify with `EnumWindows` + `PrintWindow(hwnd, hdc, 2)`; full-screen `CopyFromScreen` showed the scrcpy window black.
7. **`WScript.Shell.Run` with `cmd /c "quoted path"` silently fails.** Use an unquoted exe path with no spaces.
8. **scrcpy reports 0 fps on a static screen.** Measure fps while an animation is running.

## Related repos

📝 Background post (Korean): [sovit79.tistory.com/301](https://sovit79.tistory.com/301?utm_source=github&utm_medium=organic&utm_campaign=tistory-hub&utm_content=readme_fold7_fast_mirror_v1)

[ditto-winv](https://github.com/sovit79/ditto-winv) · [gridtile](https://github.com/sovit79/gridtile) · [session-tracker](https://github.com/sovit79/session-tracker) · [omnipad-gyro-steering](https://github.com/sovit79/omnipad-gyro-steering)

## License

MIT. This repo only contains procedures verified on one PC. No tokens are in the repo.

---

## ☕ Support (Solana)

```
7ezFFRe8fvEPPFySXcgUZoh9sHWN7De7gDCEVceVgDGm
```

SOL, USDC and USDT are all accepted at this single address (SPL network). **Funds sent on any other network are unrecoverable**; anyone asking for a different address is a scammer. For paid apps, a store purchase is the best support — coins come second.
