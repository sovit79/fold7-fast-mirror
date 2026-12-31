# AI-INSTALL — 계약서

AI 에이전트가 이 저장소를 대신 설치/검증할 때의 규칙.

1. 비밀값·토큰은 인자(argv)로 넘기지 않는다. 이 도구는 비밀값을 쓰지 않는다.
2. 설치 판정은 결과물로만 한다: `install.ps1` 실행 후 `scripts/verify.ps1`이 exit 0이어야 한다.
3. 폰 직렬(serial)은 추측하지 않는다. `adb devices -l`에서 읽은 값을 그대로 `-Serial`로 넘긴다. 무선 디버깅의 serial은 `adb-<serial>-<hash>._adb-tls-connect._tcp` 처럼 길 수 있고, `IP:5555` TCP 모드 serial은 짧다.
4. 두 대 이상의 폰이 붙어 있으면 항상 `-s <serial>`을 명시한다.
5. 폰 화면이 검은색이면 설정을 추측하지 말고 `scrcpy --list-displays`로 켜져 있는 display id를 먼저 확인한다.
6. 한글 입력이 필요하면 `--keyboard=uhid`가 들어 있는지 `fold7-mirror.vbs`에서 확인한다.
7. fps 판정은 화면에 애니메이션이 도는 동안 `%USERPROFILE%\.fold7\scrcpy.log`의 `INFO: N fps` 줄로 한다(정지 화면은 0 fps가 정상).
8. 바탕화면 경로는 `[Environment]::GetFolderPath('Desktop')`로 얻는다. `C:\Users\<name>\Desktop`을 쓰지 않는다.
9. `install.ps1`을 재실행하면 런처·watchdog·바로가기가 덮어써진다. 파라미터를 바꾸면 재실행이 곧 업데이트다.
