#Requires -Version 5.1
<#
  Verification for fold7-fast-mirror. Exit 0 = all PASS.
  Pass is judged only by artifacts: files on disk, shortcut path, adb state.
#>
param(
  [string]$Serial = "",
  [string]$WindowTitle = ""
)
$ErrorActionPreference = "Continue"
$root = Join-Path $env:USERPROFILE ".fold7"
$results = New-Object System.Collections.Generic.List[object]

function Check([string]$name, [bool]$ok, [string]$detail) {
  $results.Add([pscustomobject]@{ Check = $name; Result = if ($ok) { "PASS" } else { "FAIL" }; Detail = $detail })
}

function Find-Exe([string]$name, [string]$file, [string]$dirHint) {
  $pkgs = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages"
  if (Test-Path $pkgs) {
    $all = Get-ChildItem $pkgs -Recurse -Filter $file -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notlike "*\Links\*" }
    $hit = $all | Where-Object { $_.DirectoryName -like ("*" + $dirHint + "*") } | Select-Object -First 1
    if (-not $hit) { $hit = $all | Select-Object -First 1 }
    if ($hit) { return $hit.FullName }
  }
  $cmd = Get-Command $name -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  return ""
}

$adb = Find-Exe "adb" "adb.exe" "platform-tools"
$scrcpy = Find-Exe "scrcpy" "scrcpy.exe" "scrcpy"
Check "adb found" ($adb -ne "") $adb
Check "scrcpy found" ($scrcpy -ne "") $scrcpy
Check "launcher vbs" (Test-Path (Join-Path $root "fold7-mirror.vbs")) (Join-Path $root "fold7-mirror.vbs")
Check "watchdog ps1" (Test-Path (Join-Path $root "watchdog.ps1")) (Join-Path $root "watchdog.ps1")

$desktop = [Environment]::GetFolderPath('Desktop')
$lnks = Get-ChildItem $desktop -Filter "*.lnk" -ErrorAction SilentlyContinue
$found = $null
$ws = New-Object -ComObject WScript.Shell
foreach ($f in $lnks) {
  try {
    $s = $ws.CreateShortcut($f.FullName)
    if ($s.Arguments -like "*fold7-mirror.vbs*" -and ($WindowTitle -eq "" -or $f.BaseName -eq $WindowTitle)) { $found = $f.FullName }
  } catch {}
}
Check "desktop shortcut" ($null -ne $found) $(if ($found) { $found } else { "not found under $desktop" })

if ($Serial -ne "") {
  if ($adb -ne "") {
    & $adb connect $Serial 2>$null | Out-Null
    $state = (& $adb -s $Serial get-state 2>$null | Out-String).Trim()
    Check "adb state = device" ($state -eq "device") $state
    $size = (& $adb -s $Serial shell wm size 2>$null | Out-String).Trim()
    Check "wm size readable" ($size -match "\d+x\d+") $size
  }
}

$results | Format-Table -AutoSize | Out-String | Write-Output
if ($results | Where-Object { $_.Result -eq "FAIL" }) { exit 1 } else { exit 0 }
