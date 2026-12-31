![banner](docs/images/banner.png)

[한국어](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Español](README.es.md)

# fold7-fast-mirror

折りたたみスマホ（Galaxy Z Fold7、Android 17）の画面を Windows で 60fps 表示し、マウス・キーボードで操作する scrcpy ランチャーです。
scrcpy の既定値のままでは**黒画面**・**ハングル入力不可**・**少し使うと遅くなる**が起きます。このリポジトリは実機で検証した最終設定（`fold7-mirror.vbs`）と、実行中 60 秒ごとにスマホのバックグラウンドキャッシュを解放する監視スクリプト（`watchdog.ps1`）だけを収録しています。

```
デスクトップ\Phone Mirror.lnk   <- ダブルクリック
%USERPROFILE%\.fold7\fold7-mirror.vbs
  1) adb connect <LAN IP>:5555（失敗時は Tailscale IP にフォールバック）
  2) adb -s <serial> shell am kill-all
  3) scrcpy -s <serial> --display-id=0 --no-audio --max-size=1440 --max-fps=60 --video-bit-rate=4M --keyboard=uhid --stay-awake
  4) watchdog.ps1（60 秒ごとに am kill-all、scrcpy 終了で終了）
```

## インストール

前提：Windows 11、[scrcpy](https://github.com/Genymobile/scrcpy)（winget `Genymobile.scrcpy`、検証 v5.0.1）、adb（`Google.PlatformTools`、37.0.3）、スマホのワイヤレスデバッグ有効（TCP 5555）。

```powershell
git clone https://github.com/sovit79/fold7-fast-mirror C:\src\fold7-fast-mirror
cd C:\src\fold7-fast-mirror
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Serial 192.168.0.42:5555 -FallbackSerial 100.64.0.7:5555 -WindowTitle "Galaxy Z Fold7"
```

インストーラーは adb/scrcpy を探し、`fold7-mirror.vbs` と `watchdog.ps1` を `%USERPROFILE%\.fold7\` に書き込み、**実際のデスクトップ**（`[Environment]::GetFolderPath('Desktop')`、OneDrive リダイレクト対応）に `.lnk` を作ります。検証は `powershell -ExecutionPolicy Bypass -File .\scripts\verify.ps1 -Serial <serial>`。

## スマホの準備（1回）

1. ビルド番号を 7 回タップして開発者オプションを有効化 → USB デバッグ ON → USB 接続して許可。
2. PC で `adb tcpip 5555` を実行してケーブルを抜く。IP は `adb shell ip -4 addr show wlan0`。再起動で TCP モードは切れる。

## 最終設定と根拠

| オプション | 値 | 理由（実測） |
|---|---|---|
| `--display-id=0` | カバー画面 1080×2520 | 無しでは scrcpy 5.0.1 が `scrcpy` という仮想ディスプレイ（display 6）を作り**黒画面**になった。`--list-displays` には ON の display 0 のみ表示。 |
| `--no-audio` | オフ | 音声を送らない分の負荷を削減。 |
| `--max-size=1440` | 幅→617px | ウィンドウは約 417px 幅なので画質は同じ、エンコード負荷は 1/3。 |
| `--max-fps=60` | 60 | 59–61fps 安定、フレームスキップ 0。120 上限は 65–73fps＋スキップ 1–6 で不採用。 |
| `--video-bit-rate=4M` | 4Mbps | LAN（ping 4ms、adb RTT 約 50ms）で十分。8M でも体感差なし。 |
| `--keyboard=uhid` | 物理キーボードエミュ | 既定の `sdk` は ASCII のみ注入で**ハングルが入らない**。uhid でスマホが `scrcpy` を物理キーボードと認識し、Samsung キーボードがハングルを組成する。 |
| `am kill-all` + 60 秒 watchdog | | RAM 10.7/11GB・スワップ 7GB・スレッド 1.3 万で fps が 30–47 に低下、`am kill-all` 後に 60 へ回復。使用中に再び溜まるため 60 秒ごとに繰り返す。 |
| `--print-fps` → `scrcpy.log` | | fps の根拠をファイルに残す。 |

## 検証 — 成果物のみで判定

| 主張 | 合格条件 | 観測（2026-12-31~2027-01-01、Windows 11・Android 17・scrcpy 5.0.1） |
|---|---|---|
| LAN adb 接続 | `adb devices` が `device` | `192.168.0.42:5555 device product:q7qksx model:SM_F966N` ✓ |
| Fold7 画面表示 | scrcpy ウィンドウにスマホ UI | PrintWindow キャプチャで Cue チャット画面と通知シェードを確認 ✓ |
| 60fps 維持 | `--print-fps` ログ | 通知シェードのアニメーション中 59–61fps、スキップ 0 ✓ |
| ハングル入力 | `dumpsys input` に uhid デバイス | `15: scrcpy  Classes: KEYBOARD | ALPHAKEY  SysfsDevicePath: /sys/devices/virtual/misc/uhid/…` ✓ |
| メモリ解放の効果 | kill-all 前後の fps | 30–47 → 60 ✓ |
| 120fps 上限 | fps の向上 | 65–73fps＋スキップ → 不採用 |
| h265 | fps 維持 | 0–20fps に崩壊 → 却下 |
| デスクトップアイコン | 実 Desktop パスに .lnk | `E:\OneDrive\바탕 화면\Galaxy Z Fold7.lnk` 作成・起動確認 ✓ |

## 落とし穴

1. 折りたたみの黒画面は設定ではなく `--display-id` 未指定で作られた仮想ディスプレイ。`scrcpy --list-displays` で id を確認。
2. 既定 `sdk` キーボードはハングル不可 → `--keyboard=uhid`。代替：PC でコピーして scrcpy ウィンドウで `Ctrl+V`。
3. 遅さはスマホのメモリ圧迫。解像度・ビットレートを下げても同じ → `am kill-all` が有効。
4. デスクトップが OneDrive にリダイレクトされている場合がある → `[Environment]::GetFolderPath('Desktop')` を使う。
5. ハングルを含む `.ps1` は UTF-8 BOM 必須。本リポジトリのスクリプトは ASCII のみ。
6. scrcpy ウィンドウの検証は `PrintWindow(hwnd, hdc, 2)`。全画面 `CopyFromScreen` では黒く写った。
7. `WScript.Shell.Run` の `cmd /c "引用符付きパス"` は無言で失敗する。
8. 静止画面では scrcpy は 0 fps を報告する（正常）。アニメーション中に測ること。

## 関連リポジトリ

📝 背景記事（韓国語）: [sovit79.tistory.com/301](https://sovit79.tistory.com/301?utm_source=github&utm_medium=organic&utm_campaign=tistory-hub&utm_content=readme_fold7_fast_mirror_v1)

[ditto-winv](https://github.com/sovit79/ditto-winv) · [gridtile](https://github.com/sovit79/gridtile) · [session-tracker](https://github.com/sovit79/session-tracker) · [omnipad-gyro-steering](https://github.com/sovit79/omnipad-gyro-steering)

## ライセンス

MIT。このリポジトリは 1 台の PC で検証した手順のみを収録しています。トークンは含みません。

---

## ☕ 支援 (Solana)

```
7ezFFRe8fvEPPFySXcgUZoh9sHWN7De7gDCEVceVgDGm
```

SOL・USDC・USDT すべてこの 1 アドレスで受け取ります（SPL ネットワーク）。**SPL 以外のネットワークで送金すると回収不可**、別アドレスを要求する人物は全て詐欺です。有料アプリはストア購入が最良の支援、コインはその次です。
