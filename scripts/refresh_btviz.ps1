<#
.SYNOPSIS
    Refresh Mermaid behaviour graphs in btick2 blib/*/*.md docs (or a btick2 plant report).

.DESCRIPTION
    Invokes btick2/src/btviz.q to regenerate behaviour graphs and splices only the
    `## Behaviour Graphs` section inside each btick2/src/blib/<lib>/<lib>.md file,
    preserving all surrounding documentation (including trailing `## Testing` sections).

.EXAMPLE
    .\scripts\refresh_btviz.ps1
    .\scripts\refresh_btviz.ps1 -Lib sched
    .\scripts\refresh_btviz.ps1 -Lib tick,hk -Plumbing compact
    .\scripts\refresh_btviz.ps1 -Check
    .\scripts\refresh_btviz.ps1 -Plant cdb -Out reports/cdb_btviz.md
#>
[CmdletBinding()]
param(
    [string]$Lib = "all",
    [string]$Plant = "",
    [string]$Env = "all",
    [string]$Proc = "all",
    [ValidateSet("hide", "compact", "show")]
    [string]$Plumbing = "hide",
    [ValidateSet("TD", "LR")]
    [string]$Dir = "TD",
    [string]$Out = "",
    [switch]$Expand,
    [switch]$Check
)

$ErrorActionPreference = "Stop"

$btick2Src = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$btvizScript = Join-Path $btick2Src "btviz.q"
if (-not (Test-Path $btvizScript)) {
    throw "btviz.q not found at $btvizScript"
}

function Resolve-QExe {
    if ($env:QHOME) {
        $cand = Join-Path $env:QHOME "w64\q.exe"
        if (Test-Path $cand) { return $cand }
    }
    $cmd = Get-Command q -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    throw "Could not find q.exe (set QHOME or add q to PATH)"
}

function Write-Utf8NoBom([string]$Path, [string]$Text) {
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Text, $enc)
}

function Invoke-Btviz([string]$QExe, [string[]]$CliArgs) {
    $tmp = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), "btviz_" + [guid]::NewGuid().ToString("N") + ".md")
    try {
        $tmpFwd = $tmp -replace '\\', '/'
        $allArgs = @($btvizScript) + $CliArgs + @("-out", $tmpFwd, "-q")
        Push-Location $btick2Src
        try {
            $outText = & $QExe @allArgs 2>&1
            $rc = $LASTEXITCODE
        } finally {
            Pop-Location
        }
        if ($rc -ne 0 -or -not (Test-Path $tmp)) {
            $msg = ($outText | Out-String).Trim()
            throw "btviz.q failed (exit=$rc): $msg"
        }
        return [System.IO.File]::ReadAllText($tmp, [System.Text.Encoding]::UTF8)
    } finally {
        if (Test-Path $tmp) { Remove-Item $tmp -Force -ErrorAction SilentlyContinue }
    }
}

$qExe = Resolve-QExe

# Mode 1: btick2 plant report
if ($Plant) {
    $cliArgs = @(
        "-mode", "plant",
        "-repo", "btick2",
        "-plant", $Plant,
        "-env", $Env,
        "-proc", $Proc,
        "-plumbing", $Plumbing,
        "-dir", $Dir
    )
    if ($Expand) { $cliArgs += @("-expand", "1") }
    $generated = (Invoke-Btviz -QExe $qExe -CliArgs $cliArgs) -replace "`r`n", "`n"
    $generated = $generated.TrimEnd("`n") + "`n"

    if (-not $Out) {
        Write-Output $generated
        exit 0
    }
    $outPath = if ([System.IO.Path]::IsPathRooted($Out)) { $Out } else { Join-Path $btick2Src $Out }
    if (Test-Path $outPath) {
        $existingRaw = [System.IO.File]::ReadAllText($outPath, [System.Text.Encoding]::UTF8)
        $eol = if ($existingRaw.Contains("`r`n")) { "`r`n" } else { "`n" }
        $existingNorm = ($existingRaw -replace "`r`n", "`n").TrimEnd("`n") + "`n"
        if ($existingNorm -ceq $generated) {
            Write-Host "[OK]   $outPath (up-to-date)"
            exit 0
        }
        if ($Check) {
            Write-Host "[STALE] $outPath"
            exit 1
        }
        $final = if ($eol -eq "`r`n") { $generated -replace "`n", "`r`n" } else { $generated }
        Write-Utf8NoBom -Path $outPath -Text $final
        Write-Host "[UPD]  $outPath"
    } else {
        if ($Check) {
            Write-Host "[MISS] $outPath"
            exit 1
        }
        Write-Utf8NoBom -Path $outPath -Text $generated
        Write-Host "[NEW]  $outPath"
    }
    exit 0
}

# Mode 2: blib/<lib>/<lib>.md refresh
$allLibs = @(
    "berror", "bf", "bus", "ctrl", "heartbeat",
    "hk", "randomSeed", "sched", "setPort", "tick", "watch"
)
$targetLibs = if ($Lib -eq "all") {
    $allLibs
} else {
    $Lib.Split(",") | ForEach-Object { $_.Trim() } | Where-Object { $_ }
}

$stale = @()
$updated = @()

foreach ($libName in $targetLibs) {
    $mdPath = Join-Path $btick2Src ("blib\{0}\{0}.md" -f $libName)
    if (-not (Test-Path $mdPath)) {
        throw "blib markdown file not found: $mdPath"
    }

    $rawReport = Invoke-Btviz -QExe $qExe -CliArgs @(
        "-mode", "blib",
        "-lib", $libName,
        "-plumbing", $Plumbing,
        "-dir", $Dir
    )
    $repLines = ($rawReport -replace "`r`n", "`n").Split("`n")
    # Strip leading "## `blib` Behaviour Graphs" title emitted by .btviz.blibReport
    $startIdx = 0
    if ($repLines.Count -gt 0 -and $repLines[0] -match '^##\s+`blib`\s+Behaviour Graphs\s*$') {
        $startIdx = 1
    }
    while ($startIdx -lt $repLines.Count -and [string]::IsNullOrWhiteSpace($repLines[$startIdx])) {
        $startIdx++
    }
    $endIdx = $repLines.Count - 1
    while ($endIdx -ge $startIdx -and [string]::IsNullOrWhiteSpace($repLines[$endIdx])) {
        $endIdx--
    }
    if ($endIdx -lt $startIdx) {
        throw "btviz.q returned empty graph report for blib '$libName'"
    }
    $graphBody = ($repLines[$startIdx..$endIdx]) -join "`n"

    $existingRaw = [System.IO.File]::ReadAllText($mdPath, [System.Text.Encoding]::UTF8)
    $eol = if ($existingRaw.Contains("`r`n")) { "`r`n" } else { "`n" }
    $hasTrailingNl = $existingRaw.EndsWith("`n")
    $docLines = ($existingRaw -replace "`r`n", "`n").Split("`n")
    if ($hasTrailingNl -and $docLines.Count -gt 0 -and $docLines[$docLines.Count - 1] -eq "") {
        $docLines = $docLines[0..($docLines.Count - 2)]
    }

    $secIdx = -1
    for ($i = 0; $i -lt $docLines.Count; $i++) {
        if ($docLines[$i] -match '^##\s+Behaviour Graphs\s*$') {
            $secIdx = $i
            break
        }
    }

    $defaultNote = if ($Plumbing -eq "hide" -and $Dir -eq "TD") {
        "> Generated via ``q btviz.q -mode blib -lib $libName -q`` (default ``-plumbing hide``)."
    } else {
        "> Generated via ``q btviz.q -mode blib -lib $libName -plumbing $Plumbing -dir $Dir -q``."
    }

    if ($secIdx -ge 0) {
        # Find next top-level ## heading after ## Behaviour Graphs
        $nextH2 = -1
        for ($i = $secIdx + 1; $i -lt $docLines.Count; $i++) {
            if ($docLines[$i] -match '^##\s+') {
                $nextH2 = $i
                break
            }
        }

        # Preserve existing provenance note when using default flags to avoid churn on unchanged docs
        $noteLine = $defaultNote
        if ($Plumbing -eq "hide" -and $Dir -eq "TD") {
            $scanEnd = if ($nextH2 -ge 0) { [Math]::Min($secIdx + 4, $nextH2 - 1) } else { [Math]::Min($secIdx + 4, $docLines.Count - 1) }
            for ($j = $secIdx + 1; $j -le $scanEnd; $j++) {
                if ($docLines[$j] -match '^>\s+') {
                    $noteLine = $docLines[$j]
                    break
                }
            }
        }

        $prefix = if ($secIdx -gt 0) { ($docLines[0..($secIdx - 1)]) -join "`n" } else { "" }
        $section = "## Behaviour Graphs`n`n$noteLine`n`n$graphBody"

        if ($nextH2 -ge 0) {
            # Preserve any horizontal rule `---` immediately preceding the next ## heading
            $tailStart = $nextH2
            $k = $nextH2 - 1
            while ($k -gt $secIdx -and [string]::IsNullOrWhiteSpace($docLines[$k])) { $k-- }
            if ($k -gt $secIdx -and $docLines[$k].Trim() -eq "---") {
                $tailStart = $k
            }
            $tail = ($docLines[$tailStart..($docLines.Count - 1)]) -join "`n"
            $sep = if ($docLines[$tailStart].Trim() -eq "---") { "`n" } else { "`n`n" }
            $newDocNorm = if ($prefix) { "$prefix`n$section$sep$tail" } else { "$section$sep$tail" }
        } else {
            $newDocNorm = if ($prefix) { "$prefix`n$section" } else { $section }
        }
    } else {
        # Append new ## Behaviour Graphs section
        $trimmed = (($docLines -join "`n").TrimEnd("`n"))
        $newDocNorm = "$trimmed`n`n## Behaviour Graphs`n`n$defaultNote`n`n$graphBody"
    }

    if ($hasTrailingNl) { $newDocNorm += "`n" }
    $existingNorm = $existingRaw -replace "`r`n", "`n"

    if ($newDocNorm -ceq $existingNorm) {
        Write-Host ("[OK]    blib/{0}/{0}.md (up-to-date)" -f $libName)
    } elseif ($Check) {
        Write-Host ("[STALE] blib/{0}/{0}.md" -f $libName)
        $stale += $libName
    } else {
        $finalText = if ($eol -eq "`r`n") { $newDocNorm -replace "`n", "`r`n" } else { $newDocNorm }
        Write-Utf8NoBom -Path $mdPath -Text $finalText
        Write-Host ("[UPD]   blib/{0}/{0}.md" -f $libName)
        $updated += $libName
    }
}

if ($Check -and $stale.Count -gt 0) {
    Write-Error ("Stale blib behaviour graphs: " + ($stale -join ", "))
    exit 1
}

Write-Host ("Done. Updated={0}, Checked={1}" -f $updated.Count, $targetLibs.Count)
