![banner](docs/images/banner.png)

[한국어](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Español](README.es.md)

# fold7-fast-mirror

갤럭시 Z 폴드7(안드로이드 17) 같은 폴더블 폰의 화면을 Windows에서 60fps로 띄우고 마우스·키보드로 조작하는 scrcpy 런처입니다.
scrcpy 기본값 그대로 쓰면 폴더블에서 **검은 화면**이 나오고, **한글 입력이 안 되고**, 조금만 쓰면 **느려집니다**. 이 저장소는 그 세 가지를 실측으로 고친 최종 설정 하나(`fold7-mirror.vbs`)와, 폰 메모리가 다시 차지 않게 60초마다 백그라운드 캐시를 정리하는 감시 스크립트(`watchdog.ps1`)를 담습니다.

```
바탕화면\Phone Mirror.lnk   ← 더블클릭
        │
        ▼
%USERPROFILE%\.fold7\fold7-mirror.vbs
   1) adb connect  <LAN IP>:5555   (같은 Wi-Fi, 실패 시 Tailscale IP로 폴백)
   2) adb -s <serial> shell am kill-all        ← 폰 메모리 정리
   3) scrcpy -s <serial> --display-id=0 --no-audio --max-size=1440 \
             --max-fps=60 --video-bit-rate=4M --keyboard=uhid --stay-awake
   4) watchdog.ps1 (60초마다 am kill-all, scrcpy 종료 시 같이 종료)
```

## 설치

전제: Windows 11, [scrcpy](https://github.com/Genymobile/scrcpy)(winget `Genymobile.scrcpy`, 검증 v5.0.1), adb (`Google.PlatformTools`, 37.0.3), 폰에서 무선 디버깅(TCP 5555)이 켜져 있을 것.

PowerShell:

```powershell
git clone https://github.com/sovit79/fold7-fast-mirror C:\src\fold7-fast-mirror
cd C:\src\fold7-fast-mirror
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Serial 192.168.0.42:5555 -FallbackSerial 100.64.0.7:5555 -WindowTitle "Galaxy Z Fold7"
```

- `-Serial` : 폰의 LAN IP:5555 (같은 Wi-Fi). `adb devices`에 보이는 그대로.
- `-FallbackSerial` : LAN이 안 될 때 쓸 두 번째 주소(Tailscale IP:5555, 선택).
- `-WindowTitle` : 창 제목이자 바탕화면 바로가기 이름.
- `-NoShortcut` : 바탕화면 아이콘을 만들지 않음.

설치 스크립트가 하는 일: adb/scrcpy 경로를 찾아 `%USERPROFILE%\.fold7\`에 `fold7-mirror.vbs`·`watchdog.ps1`을 쓰고, **실제 바탕화면**(`[Environment]::GetFolderPath('Desktop')` — OneDrive 리디렉션이면 그 경로)에 `.lnk`를 만듭니다. 설치 후 검증은 `powershell -ExecutionPolicy Bypass -File .\scripts\verify.ps1 -Serial <serial>`.

## 폰 준비 (한 번만)

1. 폰: `설정 → 휴대전화 정보 → 소프트웨어 정보 → 빌드번호` 7번 눌러 개발자 옵션 켜기.
2. `설정 → 개발자 옵션 → USB 디버깅` 켜고 USB로 PC에 연결 → 폰의 "USB 디버깅을 허용할까요?"에서 항상 허용.
3. PC에서 `adb tcpip 5555` → 케이블 빼기. 폰 IP는 `adb shell ip -4 addr show wlan0`.
   - 폰이 재부팅되면 TCP 모드가 꺼진다. 그때만 다시 USB 연결 후 `adb tcpip 5555`.
   - 무선 디버깅을 켜 두면 케이블 없이 `adb pair`로 붙일 수도 있다(페어링은 폰에 뜨는 포트+6자리 코드 필요).

## 최종 설정과 근거

| 옵션 | 값 | 이유 (실측) |
|---|---|---|
| `--display-id=0` | 커버 화면 1080×2520 | 이 옵션 없이 실행하면 scrcpy 5.0.1이 `scrcpy`라는 가상 디스플레이(display 6)를 만들어 **검은 화면**만 보여줬다. `--list-displays`에는 켜져 있는 화면 0만 나온다. |
| `--no-audio` | 끊 | 소리를 쓰지 않으면 오디오 스트리밍 자원을 아낀다. |
| `--max-size=1440` | 1080→617px 폭 | 창이 ~417px 폭이라 화질 차이는 없고, 인코딩/디코딩할 픽셀이 1/3로 줄어 반응이 빨라진다. |
| `--max-fps=60` | 60 | 60fps 유지(프레임 스킵 0) 확인. 120 캡은 65~73fps에 스킵 1~6개로 오히려 불안정. |
| `--video-bit-rate=4M` | 4Mbps | LAN 왕복 ~50ms·4ms ping 환경에서 충분. 8M으로 올려도 체감 차이 없음. |
| `--keyboard=uhid` | 하드웨어 키보드 에뮬 | 기본 `sdk` 모드는 ASCII만 주입해 **한글이 안 들어간다**. uhid는 폰이 `scrcpy`를 물리 키보드로 인식하고 삼성 키보드가 한글을 조합한다. |
| `am kill-all` + 60초 watchdog | | 폰 RAM 11GB 중 10.7GB·스왑 7GB·스레드 1.3만 상태에서 fps가 30~47로 떨어지던 것이 `am kill-all` 뒤 60fps로 회복됐다. 쓰는 동안 다시 차므로 scrcpy가 켜져 있는 동안 60초마다 반복한다. |
| `--print-fps` → `scrcpy.log` | | fps 근거를 파일로 남긴다. |

## 검증 — 성공 판정은 결과물로만

| 주장 | 통과 조건 | 관찰 (2026-12-31~2027-01-01, Windows 11 · Android 17 · scrcpy 5.0.1) |
|---|---|---|
| LAN adb 연결 | `adb devices`에 `device` 상태 | `192.168.0.42:5555 device product:q7qksx model:SM_F966N` ✓ |
| 폴드7 화면 표시 | scrcpy 창 캡처에 폰 UI | PrintWindow 캡처에서 폰의 Cue 채팅 화면·알림창 확인 ✓ |
| 60fps 유지 | `--print-fps` 로그 | 알림창 애니메이션 중 59~61fps, frames skipped 0 ✓ |
| 한글 키보드 | `dumpsys input`에 uhid 장치 | `15: scrcpy  Classes: KEYBOARD | ALPHAKEY  SysfsDevicePath: /sys/devices/virtual/misc/uhid/…` ✓ |
| 메모리 정리 효과 | kill-all 전후 fps | 전 30~47 → 후 60 ✓ |
| 120fps 캡 | fps 상승 여부 | 65~73fps + 스킵 1~6 → 채택 안 함 |
| h265 | fps 유지 여부 | 0~20fps로 붕괴 → 기각 |
| 바탕화면 아이콘 | 실제 Desktop 경로에 .lnk | `E:\OneDrive\바탕 화면\Galaxy Z Fold7.lnk` 생성·더블클릭 실행 → scrcpy PID 확인 ✓ |

## 함정

1. **폴더블 검은 화면은 설정 탓이 아니다.** `--display-id` 없이 scrcpy 5.0.1이 만든 가상 디스플레이가 범인이다. `scrcpy --list-displays`로 켜진 화면 id를 먼저 확인하고 `--display-id=<id>`를 붙인다.
2. **한글이 안 되는 건 scrcpy 기본 `sdk` 키보드의 한계.** `--keyboard=uhid`로 켜면 폰이 물리 키보드로 인식해 한글 조합이 된다. 물리 키보드 레이아웃(폰 설정 → 언어 및 입력 → 물리 키보드)이 `english_us`여도 삼성 키보드가 한국어로 조합했다. 보조 수단: PC에서 복사 → scrcpy 창에서 `Ctrl+V`(MOD+v).
3. **느려짐은 설정이 아니라 폰의 메모리 압박.** RAM 96% 사용 + 스왑 7GB + AP 51°C(Thermal Status 2)면 인코더가 밀려 30~47fps. 해상도·비트레이트를 낮춰도 그대로다 → `am kill-all` 주기 실행이 정답.
4. **바탕화면이 OneDrive로 리디렉션돼 있을 수 있다.** `C:\Users\<name>\Desktop`에 만들면 안 보인다. `[Environment]::GetFolderPath('Desktop')` 또는 `SHGetFolderPathW`로 실제 경로를 얻어 만든다.
5. **`.lnk`를 `WScript.Shell.CreateShortcut`에 넘길 때 스크립트 파일에 한글이 있으면 PowerShell 5.1이 cp949로 읽어 경로가 깨진다.** 한글 파일명/설명이 들어가는 `.ps1`은 UTF-8 BOM으로 저장한다. 이 저장소의 스크립트는 ASCII만 쓴다.
6. **`Get-Process <name>.MainWindowTitle`으로 scrcpy 창을 찾으면 비어 있을 때가 있다.** `EnumWindows`+`GetWindowTextW`/`PrintWindow`로 확인해야 실제 창 내용(폰 화면)을 검증할 수 있다. `CopyFromScreen` 전체 화면 캡처에는 scrcpy 창이 검게 나왔다 — `PrintWindow(hwnd, hdc, 2)`로 창 단위 캡처.
7. **scrcpy를 WScript.Shell.Run으로 띄울 때 `cmd /c "quoted path"`는 조용히 실패한다.** 경로에 공백이 없으면 인용부호 없이 `cmd /c C:\...\scrcpy.exe -s … > log 2>&1` 형식으로 쓴다.
8. **폰에서 다른 앱이 돌고 있으면 fps는 그만큼 떨어진다.** 화면이 움직이지 않으면 scrcpy는 0 fps로 보고한다(정상). fps는 애니메이션이 도는 동안 재야 의미가 있다.

## 관련 저장소

📝 배경 설명 글: [sovit79.tistory.com/301](https://sovit79.tistory.com/301?utm_source=github&utm_medium=organic&utm_campaign=tistory-hub&utm_content=readme_fold7_fast_mirror_v1)

[ditto-winv](https://github.com/sovit79/ditto-winv) · [gridtile](https://github.com/sovit79/gridtile) · [session-tracker](https://github.com/sovit79/session-tracker) · [omnipad-gyro-steering](https://github.com/sovit79/omnipad-gyro-steering)

## 라이선스

MIT. 이 저장소는 한 대의 PC에서 검증한 절차만 담는다. 토큰은 저장소에 없다.

---

## ☕ 후원 (Solana)

```
7ezFFRe8fvEPPFySXcgUZoh9sHWN7De7gDCEVceVgDGm
```

SOL·USDC·USDT 모두 이 주소 하나로 받는다 (SPL 네트워크). **SPL 외 네트워크로 보내면 회수 불가**이며, 이 주소와 다른 주소를 요구하는 사람은 전부 사기다. 유료 앱은 스토어 구매가 가장 좋은 후원, 코인은 그 다음이다.
