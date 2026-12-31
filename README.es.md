![banner](docs/images/banner.png)

[한국어](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Español](README.es.md)

# fold7-fast-mirror

Lanzador de scrcpy que refleja en Windows un móvil plegable (Galaxy Z Fold7, Android 17) a 60fps con control de ratón y teclado.
Con los valores por defecto de scrcpy aparecen **pantalla negra**, **sin entrada de hangul** y **lentitud tras un rato de uso**. Este repositorio guarda solo la configuración final verificada en un equipo real (`fold7-mirror.vbs`) y un vigilante (`watchdog.ps1`) que libera apps en segundo plano del móvil cada 60 segundos mientras scrcpy está abierto.

```
Escritorio\Phone Mirror.lnk   <- doble clic
%USERPROFILE%\.fold7\fold7-mirror.vbs
  1) adb connect <IP LAN>:5555 (si falla, usa la IP de Tailscale)
  2) adb -s <serial> shell am kill-all
  3) scrcpy -s <serial> --display-id=0 --no-audio --max-size=1440 --max-fps=60 --video-bit-rate=4M --keyboard=uhid --stay-awake
  4) watchdog.ps1 (am kill-all cada 60s, termina con scrcpy)
```

## Instalación

Requisitos: Windows 11, [scrcpy](https://github.com/Genymobile/scrcpy) (winget `Genymobile.scrcpy`, probado v5.0.1), adb (`Google.PlatformTools`, 37.0.3) y depuración inalámbrica activa en el móvil (TCP 5555).

```powershell
git clone https://github.com/sovit79/fold7-fast-mirror C:\src\fold7-fast-mirror
cd C:\src\fold7-fast-mirror
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Serial 192.168.0.42:5555 -FallbackSerial 100.64.0.7:5555 -WindowTitle "Galaxy Z Fold7"
```

El instalador busca adb/scrcpy, escribe `fold7-mirror.vbs` y `watchdog.ps1` en `%USERPROFILE%\.fold7\`, y crea el `.lnk` en el **escritorio real** (`[Environment]::GetFolderPath('Desktop')`, soporta la redirección de OneDrive). Verificación: `powershell -ExecutionPolicy Bypass -File .\scripts\verify.ps1 -Serial <serial>`.

## Preparación del móvil (una vez)

1. Pulsa 7 veces el número de compilación → activa Depuración USB → conecta por USB y acepta "Permitir siempre".
2. En el PC: `adb tcpip 5555` y desconecta el cable. IP del móvil: `adb shell ip -4 addr show wlan0`. El modo TCP se pierde al reiniciar.

## Ajustes finales y por qué

| Opción | Valor | Motivo (medido) |
|---|---|---|
| `--display-id=0` | pantalla externa 1080×2520 | Sin ella scrcpy 5.0.1 crea una pantalla virtual `scrcpy` (display 6) que muestra **negro**. `--list-displays` solo lista la pantalla encendida (0). |
| `--no-audio` | off | Evita el tráfico de audio. |
| `--max-size=1440` | ancho→617px | La ventana mide ~417px: misma nitidez y 1/3 del trabajo de códec. |
| `--max-fps=60` | 60 | 59–61fps estables, 0 fotogramas descartados. El límite 120 dio 65–73fps con descartes → descartado. |
| `--video-bit-rate=4M` | 4Mbps | Suficiente en LAN (ping 4ms, RTT adb ~50ms); 8M no aportó diferencia. |
| `--keyboard=uhid` | teclado físico emulado | El modo `sdk` por defecto solo inyecta ASCII, así que **el hangul se pierde**. Con uhid el móvil ve `scrcpy` como teclado físico y Samsung Keyboard compone hangul. |
| `am kill-all` + watchdog 60s | | Con 10.7/11GB de RAM usada, 7GB de swap y ~13k hilos, los fps caían a 30–47 y volvían a 60 tras `am kill-all`. Se repite cada 60s mientras scrcpy está abierto. |
| `--print-fps` → `scrcpy.log` | | Guarda la evidencia de fps. |

## Verificación — solo se juzga por artefactos

| Afirmación | Condición de paso | Observado (2026-12-31~2027-01-01, Windows 11 · Android 17 · scrcpy 5.0.1) |
|---|---|---|
| Conexión adb por LAN | estado `device` en `adb devices` | `192.168.0.42:5555 device product:q7qksx model:SM_F966N` ✓ |
| Pantalla del Fold7 visible | UI del móvil en la captura de la ventana | captura PrintWindow con la pantalla de Cue y la barra de notificaciones ✓ |
| 60fps sostenidos | log de `--print-fps` | 59–61fps durante la animación, 0 descartes ✓ |
| Teclado hangul | dispositivo uhid en `dumpsys input` | `15: scrcpy  Classes: KEYBOARD | ALPHAKEY  SysfsDevicePath: /sys/devices/virtual/misc/uhid/…` ✓ |
| Efecto de la limpieza | fps antes/después de kill-all | 30–47 → 60 ✓ |
| Límite 120fps | mejora de fps | 65–73fps con descartes → no adoptado |
| h265 | fps mantenidos | cae a 0–20fps → rechazado |
| Icono de escritorio | .lnk en Desktop real | `E:\OneDrive\바탕 화면\Galaxy Z Fold7.lnk` creado y ejecutado ✓ |

## Trampas

1. La pantalla negra en plegables no es por los flags: sin `--display-id` se crea una pantalla virtual. Usa `scrcpy --list-displays`.
2. El teclado `sdk` por defecto no acepta hangul → `--keyboard=uhid`. Alternativa: copiar en el PC y `Ctrl+V` en la ventana.
3. La lentitud es presión de memoria del móvil → reduce resolución/bitrate no cambia nada; `am kill-all` sí.
4. El escritorio puede estar redirigido a OneDrive → usa `[Environment]::GetFolderPath('Desktop')`.
5. Un `.ps1` con caracteres coreanos necesita BOM UTF-8; aquí los scripts son ASCII.
6. Verifica la ventana con `PrintWindow(hwnd, hdc, 2)`; `CopyFromScreen` la capturó en negro.
7. `WScript.Shell.Run` con `cmd /c "ruta entre comillas"` falla en silencio.
8. scrcpy informa 0 fps con pantalla estática (normal): mide durante una animación.

## Repos relacionados

📝 Artículo de fondo (coreano): [sovit79.tistory.com/301](https://sovit79.tistory.com/301?utm_source=github&utm_medium=organic&utm_campaign=tistory-hub&utm_content=readme_fold7_fast_mirror_v1)

[ditto-winv](https://github.com/sovit79/ditto-winv) · [gridtile](https://github.com/sovit79/gridtile) · [session-tracker](https://github.com/sovit79/session-tracker) · [omnipad-gyro-steering](https://github.com/sovit79/omnipad-gyro-steering)

## Licencia

MIT. Este repositorio solo contiene procedimientos verificados en un PC. No incluye tokens.

---

## ☕ Donaciones (Solana)

```
7ezFFRe8fvEPPFySXcgUZoh9sHWN7De7gDCEVceVgDGm
```

SOL, USDC y USDT se reciben en esta única dirección (red SPL). **Enviar por otra red es irrecuperable**; cualquiera que pida otra dirección es estafador. Para apps de pago, comprar en la tienda es el mejor apoyo; las monedas van después.
