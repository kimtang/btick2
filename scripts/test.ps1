<#
.SYNOPSIS
  Cross-platform PowerShell test runner for btick2 (Windows PowerShell 5.1+ / pwsh).

.EXAMPLE
  .\scripts\test.ps1
  .\scripts\test.ps1 -Workers 4
  .\scripts\test.ps1 -Isolate
  .\scripts\test.ps1 -Mode coverage -Root blib
  .\scripts\test.ps1 -Mode full
#>
param(
  [ValidateSet('test','coverage','bootstrap','validate','systest','full')]
  [string]$Mode = 'test',
  [ValidateSet('all','qlib','blib')]
  [string]$Root = 'all',
  [string]$Lib = 'all',
  [switch]$Isolate,
  [int]$Workers = 0,
  [int]$Timeout = 60,
  [string]$QExe = ''
)

$ErrorActionPreference = 'Stop'

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

if (-not $QExe) {
  if ($env:QHOME -and (Test-Path (Join-Path $env:QHOME 'w64\q.exe'))) {
    $QExe = Join-Path $env:QHOME 'w64\q.exe'
  } elseif (Get-Command q -ErrorAction SilentlyContinue) {
    $QExe = (Get-Command q).Source
  } else {
    Write-Error "Could not locate q executable. Set QHOME or pass -QExe."
    exit 1
  }
}

$TmpHome = Join-Path ([System.IO.Path]::GetTempPath()) ("btick2_test_home_" + [guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Path $TmpHome -Force | Out-Null

$OldBtick2 = $env:btick2
$OldHome = $env:btick2Home
$env:btick2 = $RepoRoot
$env:btick2Home = $TmpHome

$BeforeQ = @(Get-Process -Name q -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Id)

function Invoke-Q {
  param([string[]]$QArgs)
  Push-Location $RepoRoot
  try {
    & $QExe @QArgs | Out-Host
    return [int]$LASTEXITCODE
  } finally {
    Pop-Location
  }
}

function Invoke-PlantValidate {
  $plants = Get-ChildItem (Join-Path $RepoRoot 'plant') -Filter '*.json' -ErrorAction SilentlyContinue | Sort-Object Name
  foreach ($p in $plants) {
    $name = [System.IO.Path]::GetFileNameWithoutExtension($p.Name)
    $rc = Invoke-Q @('pm2.q', '-repo', 'btick2', '-plant', $name, 'validate', '-q')
    if ($rc -ne 0) {
      Write-Host "Plant validation FAILED: $name (exit $rc)" -ForegroundColor Red
      return $rc
    }
  }
  return 0
}

$ExitCode = 0
try {
  $sw = [System.Diagnostics.Stopwatch]::StartNew()

  if ($Mode -eq 'bootstrap' -or $Mode -eq 'full') {
    Write-Host "=== qtx bootstrap ===" -ForegroundColor Cyan
    $rc = Invoke-Q @('qlib/qtx/bootstrap.q')
    if ($rc -ne 0) { $ExitCode = $rc; throw "qtx bootstrap failed (exit $rc)" }
  }

  if ($Mode -eq 'validate' -or $Mode -eq 'full') {
    Write-Host "=== plant validation ===" -ForegroundColor Cyan
    $rc = Invoke-PlantValidate
    if ($rc -ne 0) { $ExitCode = $rc; throw "plant validation failed (exit $rc)" }
  }

  if ($Mode -eq 'test' -or $Mode -eq 'coverage') {
    $qArgs = @('qtx.q', '-repo', 'btick2', '-root', $Root, '-lib', $Lib, '-timeout', "$Timeout")
    if ($Isolate) { $qArgs += @('-isolate', '1') }
    elseif ($Workers -gt 0) { $qArgs += @('-workers', "$Workers") }
    $qArgs += @($Mode, 'all')
    Write-Host "=== qtx $Mode (root=$Root, lib=$Lib, isolate=$Isolate, workers=$Workers) ===" -ForegroundColor Cyan
    $rc = Invoke-Q $qArgs
    if ($rc -ne 0) { $ExitCode = $rc }
  }

  if ($Mode -eq 'full') {
    Write-Host "=== qtx coverage all (in-process) ===" -ForegroundColor Cyan
    $rc = Invoke-Q @('qtx.q', '-repo', 'btick2', '-root', $Root, '-lib', $Lib, '-timeout', "$Timeout", 'coverage', 'all')
    if ($rc -ne 0) { $ExitCode = $rc; throw "coverage run failed (exit $rc)" }

    $w = if ($Workers -gt 0) { $Workers } else { 4 }
    Write-Host "=== qtx test all (-workers $w) ===" -ForegroundColor Cyan
    $rc = Invoke-Q @('qtx.q', '-repo', 'btick2', '-root', $Root, '-lib', $Lib, '-workers', "$w", '-timeout', "$Timeout", 'test', 'all')
    if ($rc -ne 0) { $ExitCode = $rc; throw "worker pool run failed (exit $rc)" }

    if ($Isolate) {
      Write-Host "=== qtx test all (-isolate 1) ===" -ForegroundColor Cyan
      $rc = Invoke-Q @('qtx.q', '-repo', 'btick2', '-root', $Root, '-lib', $Lib, '-isolate', '1', '-timeout', "$Timeout", 'test', 'all')
      if ($rc -ne 0) { $ExitCode = $rc; throw "isolated run failed (exit $rc)" }
    }
  }

  if ($Mode -eq 'systest' -or $Mode -eq 'full') {
    Write-Host "=== systest (multi-process plant integration tests) ===" -ForegroundColor Cyan
    $sysCfg = (Join-Path $RepoRoot 'systest\systest.json') -replace '\\','/'
    $sysArgs = @('qtx.q', '-config', $sysCfg, '-repo', 'systest', '-lib', $Lib, '-timeout', "$Timeout", 'test', 'all')
    $rc = Invoke-Q $sysArgs
    if ($rc -ne 0) { $ExitCode = $rc; if ($Mode -eq 'full') { throw "systest failed (exit $rc)" } }
  }

  $sw.Stop()
  Write-Host ("Finished in {0:N2}s (exit={1})" -f $sw.Elapsed.TotalSeconds, $ExitCode) -ForegroundColor $(if ($ExitCode -eq 0) { 'Green' } else { 'Red' })
} catch {
  Write-Host "ERROR: $_" -ForegroundColor Red
  if ($ExitCode -eq 0) { $ExitCode = 1 }
} finally {
  $env:btick2 = $OldBtick2
  $env:btick2Home = $OldHome
  Remove-Item -Recurse -Force $TmpHome -ErrorAction SilentlyContinue

  $AfterQ = @(Get-Process -Name q -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Id)
  $Leaked = @($AfterQ | Where-Object { $BeforeQ -notcontains $_ })
  if ($Leaked.Count -gt 0) {
    Write-Host ("WARNING: {0} new q.exe process(es) still running after tests (PIDs: {1})" -f $Leaked.Count, ($Leaked -join ', ')) -ForegroundColor Yellow
  }
}

exit $ExitCode
