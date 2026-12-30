#requires -Version 5.1
<#
.SYNOPSIS
  Read-only Claude Desktop / Umber Finch device-check audit for Windows.

.DESCRIPTION
  Finds Claude Desktop installs, reports the highest version, checks for
  confirmed Umber Finch indicators (umber-finch.bin and selected app.asar
  strings), and prints one UFA1 line suitable for an RMM custom field.
  No network calls, no installs, no uninstalls, no deletions.

  Indicators and fixed versions: see ../references/sources.md
#>
[CmdletBinding()]
param(
    [ValidateSet('stdout', 'datto', 'ninjaone', 'syncro', 'superops', 'cwautomate', 'atera', 'kaseyavsa')]
    [string]$Rmm = 'stdout',
    [ValidatePattern('^[A-Za-z][A-Za-z0-9_]*$')][string]$Field = 'ClaudeDesktopDeviceCheck',
    [ValidateRange(1, 30)][int]$Udf = 30,
    [ValidateRange(100, 65535)][int]$MaxLength = 255
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'
$script:ScanStatus = 'ok'
$script:InstallCount = 0
$script:Versions = New-Object System.Collections.Generic.List[string]
$script:Traces = New-Object 'System.Collections.Generic.HashSet[string]'

function Write-PartialStatus { $script:ScanStatus = 'partial' }

function ConvertTo-VersionObject {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return $null }
    if ($Text -notmatch '^(\d+)(?:\.(\d+))?(?:\.(\d+))?') { return $null }
    $a = [int]$Matches[1]
    $b = if ($Matches[2]) { [int]$Matches[2] } else { 0 }
    $c = if ($Matches[3]) { [int]$Matches[3] } else { 0 }
    return [pscustomobject]@{ Text = "$a.$b.$c"; A = $a; B = $b; C = $c }
}

function Test-IsFixedVersion {
    param($Ver)
    if ($null -eq $Ver) { return $false }
    if ($Ver.A -eq 19) {
        return ($Ver.B -gt 39161) -or (($Ver.B -eq 39161) -and ($Ver.C -ge 8))
    }
    if ($Ver.A -ge 20) {
        return ($Ver.B -gt 3155) -or (($Ver.B -eq 3155) -and ($Ver.C -ge 2))
    }
    return $false
}

function Compare-VersionObjects {
    param($Left, $Right)
    if ($null -eq $Left) { return -1 }
    if ($null -eq $Right) { return 1 }
    if ($Left.A -ne $Right.A) { return $Left.A.CompareTo($Right.A) }
    if ($Left.B -ne $Right.B) { return $Left.B.CompareTo($Right.B) }
    return $Left.C.CompareTo($Right.C)
}

function Test-RegularFile {
    param([string]$Path)
    try {
        if (-not (Test-Path -LiteralPath $Path)) { return $false }
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        if ($item -isnot [System.IO.FileInfo]) { return $false }
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $false }
        return $true
    } catch {
        Write-PartialStatus
        return $false
    }
}

function Test-AsarIndicators {
    param([string]$AsarPath)
    if (-not (Test-RegularFile $AsarPath)) { return }
    try {
        # Cap read size to keep RMM jobs bounded (app.asar is large; scan in chunks).
        $stream = [System.IO.File]::Open($AsarPath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
        try {
            $buffer = New-Object byte[] (1024 * 1024)
            $carry = New-Object byte[] 0
            $needles = @('umber-finch', 'umberFinch', 'sendUmberFinch', 'umberFinchAsk', '4002574122')
            $maxNeedle = ($needles | ForEach-Object { $_.Length } | Measure-Object -Maximum).Maximum
            $latin1 = [Text.Encoding]::GetEncoding(28591)
            $foundUmber = $false
            $foundGate = $false
            $maxBytes = 200 * 1024 * 1024
            $readTotal = 0
            while ($readTotal -lt $maxBytes) {
                $n = $stream.Read($buffer, 0, $buffer.Length)
                if ($n -le 0) { break }
                $readTotal += $n
                $chunk = New-Object byte[] ($carry.Length + $n)
                [Array]::Copy($carry, 0, $chunk, 0, $carry.Length)
                [Array]::Copy($buffer, 0, $chunk, $carry.Length, $n)
                # Latin-1 maps every byte 1:1 so ASCII needles are found in binary asar data.
                $text = $latin1.GetString($chunk)
                if (-not $foundUmber) {
                    if ($text.Contains('umber-finch') -or $text.Contains('umberFinch') -or $text.Contains('sendUmberFinch') -or $text.Contains('umberFinchAsk')) {
                        $foundUmber = $true
                        [void]$script:Traces.Add('asar')
                    }
                }
                if (-not $foundGate -and $text.Contains('4002574122')) {
                    $foundGate = $true
                    [void]$script:Traces.Add('gate')
                }
                if ($foundUmber -and $foundGate) { break }
                $keep = [Math]::Min([Math]::Max($maxNeedle - 1, 0), $chunk.Length)
                $carry = New-Object byte[] $keep
                [Array]::Copy($chunk, $chunk.Length - $keep, $carry, 0, $keep)
            }
            if ($readTotal -ge $maxBytes) { Write-PartialStatus }
        } finally {
            $stream.Dispose()
        }
    } catch {
        Write-PartialStatus
    }
}

function Find-LooseBin {
    param([string]$Root)
    if (-not (Test-Path -LiteralPath $Root)) { return }
    try {
        Get-ChildItem -LiteralPath $Root -Filter 'umber-finch.bin' -File -Recurse -Force -ErrorAction SilentlyContinue |
            Where-Object { ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0 } |
            ForEach-Object { [void]$script:Traces.Add('bin') }
    } catch {
        Write-PartialStatus
    }
}

function Get-VersionFromRoot {
    param([string]$Root)
    $candidates = New-Object System.Collections.Generic.List[string]
    try {
        Get-ChildItem -LiteralPath $Root -Directory -ErrorAction SilentlyContinue | ForEach-Object {
            if ($_.Name -match '^app-(\d+(?:\.\d+){1,3})$') { $candidates.Add($Matches[1]) }
        }
        $exe = Join-Path $Root 'Claude.exe'
        if (Test-RegularFile $exe) {
            $fv = [Diagnostics.FileVersionInfo]::GetVersionInfo($exe).ProductVersion
            if ($fv) { $candidates.Add(($fv -split '[+\s]')[0]) }
        }
        Get-ChildItem -LiteralPath $Root -Filter 'AnthropicClaude-*-full.nupkg' -File -Recurse -ErrorAction SilentlyContinue |
            ForEach-Object {
                if ($_.Name -match 'AnthropicClaude-(\d+(?:\.\d+){1,3})-full\.nupkg$') { $candidates.Add($Matches[1]) }
            }
    } catch {
        Write-PartialStatus
    }
    $best = $null
    foreach ($c in $candidates) {
        $v = ConvertTo-VersionObject $c
        if ($null -eq $v) { continue }
        if ((Compare-VersionObjects $v $best) -gt 0) { $best = $v }
    }
    return $best
}

function Inspect-InstallRoot {
    param([string]$Root)
    if ([string]::IsNullOrWhiteSpace($Root)) { return }
    if (-not (Test-Path -LiteralPath $Root)) { return }
    $script:InstallCount++
    $ver = Get-VersionFromRoot $Root
    if ($null -ne $ver) { $script:Versions.Add($ver.Text) }
    Find-LooseBin $Root
    try {
        Get-ChildItem -LiteralPath $Root -Filter 'app.asar' -File -Recurse -Force -ErrorAction SilentlyContinue |
            Where-Object { ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0 } |
            Select-Object -First 5 |
            ForEach-Object { Test-AsarIndicators $_.FullName }
    } catch {
        Write-PartialStatus
    }
}

function Get-UserProfileRoots {
    $roots = New-Object 'System.Collections.Generic.HashSet[string]'
    try {
        foreach ($key in Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList' -ErrorAction Stop) {
            if ($key.PSChildName -notmatch '^S-1-(5-21|12-1)-[0-9-]+(\.bak)?$') { continue }
            $path = [Environment]::ExpandEnvironmentVariables((Get-ItemProperty $key.PSPath).ProfileImagePath)
            if ($path -and (Test-Path -LiteralPath $path)) { [void]$roots.Add($path) }
            elseif ($path) { Write-PartialStatus }
        }
    } catch {
        Write-PartialStatus
    }
    if ($env:USERPROFILE) { [void]$roots.Add($env:USERPROFILE) }
    return $roots
}

# Per-user Squirrel installs: LOCALAPPDATA\AnthropicClaude (nupkg prefix AnthropicClaude-*-full.nupkg).
foreach ($profile in Get-UserProfileRoots) {
    $anthropic = Join-Path $profile 'AppData\Local\AnthropicClaude'
    Inspect-InstallRoot $anthropic
    foreach ($extra in @(
            (Join-Path $profile 'AppData\Local\Programs\Claude'),
            (Join-Path $profile 'AppData\Local\Claude')
        )) {
        if (Test-Path -LiteralPath $extra) { Inspect-InstallRoot $extra }
    }
}

# Uninstall registry (HKLM + WOW6432Node + loaded HKU): DisplayName Claude, publisher Anthropic.
$uninstallPaths = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
try {
    Get-ChildItem 'HKU:' -ErrorAction SilentlyContinue | ForEach-Object {
        $p = Join-Path $_.PSPath 'Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
        $uninstallPaths += $p
    }
} catch {
    Write-PartialStatus
}

foreach ($pattern in $uninstallPaths) {
    try {
        $props = @(Get-ItemProperty $pattern -ErrorAction SilentlyContinue)
        foreach ($entry in $props) {
            $name = [string]$entry.DisplayName
            $publisher = [string]$entry.Publisher
            if ($name -notmatch '^Claude(\s|$)') { continue }
            if ($publisher -and $publisher -notmatch 'Anthropic') { continue }
            $loc = [string]$entry.InstallLocation
            if ($loc) { Inspect-InstallRoot $loc.TrimEnd('\') }
            $verText = [string]$entry.DisplayVersion
            $v = ConvertTo-VersionObject $verText
            if ($null -ne $v) {
                $script:InstallCount = [Math]::Max($script:InstallCount, 1)
                $script:Versions.Add($v.Text)
            }
        }
    } catch {
        Write-PartialStatus
    }
}

# MSIX / AppX packages whose name or package family contains Claude (no invented family ID).
try {
    $packages = @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object {
        ($_.Name -match 'Claude') -or ($_.PackageFullName -match 'Claude')
    })
    foreach ($pkg in $packages) {
        $script:InstallCount++
        $v = ConvertTo-VersionObject ([string]$pkg.Version)
        if ($null -ne $v) { $script:Versions.Add($v.Text) }
        if ($pkg.InstallLocation) {
            Inspect-InstallRoot $pkg.InstallLocation
        }
    }
} catch {
    # AllUsers may require elevation; fall back without failing closed as error.
    try {
        Get-AppxPackage -ErrorAction SilentlyContinue | Where-Object {
            ($_.Name -match 'Claude') -or ($_.PackageFullName -match 'Claude')
        } | ForEach-Object {
            $script:InstallCount++
            $v = ConvertTo-VersionObject ([string]$_.Version)
            if ($null -ne $v) { $script:Versions.Add($v.Text) }
            if ($_.InstallLocation) { Inspect-InstallRoot $_.InstallLocation }
        }
    } catch {
        Write-PartialStatus
    }
}

$best = $null
foreach ($text in $script:Versions) {
    $v = ConvertTo-VersionObject $text
    if ((Compare-VersionObjects $v $best) -gt 0) { $best = $v }
}

$inst = if ($script:InstallCount -gt 0) { 1 } else { 0 }
$verToken = if ($null -ne $best) { $best.Text } else { 'none' }
if ($inst -eq 0) {
    $fixed = 'na'
    $rec = 'none'
    $traceToken = 'none'
} elseif ($null -eq $best) {
    $fixed = 'na'
    $rec = 'unknown'
    $traceToken = if ($script:Traces.Count -gt 0) { (($script:Traces | Sort-Object) -join ',') } else { 'none' }
    if ($script:Traces.Count -gt 0) { $rec = 'update' }
} else {
    $isFixed = Test-IsFixedVersion $best
    $fixed = if ($isFixed) { '1' } else { '0' }
    $traceToken = if ($script:Traces.Count -gt 0) { (($script:Traces | Sort-Object) -join ',') } else { 'none' }
    if (-not $isFixed -or $script:Traces.Count -gt 0) { $rec = 'update' }
    else { $rec = 'none' }
}

if ($script:ScanStatus -ne 'ok' -and $rec -eq 'none' -and $inst -eq 1) { $rec = 'unknown' }

$ts = [DateTime]::UtcNow.ToString("yyyyMMdd'T'HHmmss'Z'", [Globalization.CultureInfo]::InvariantCulture)
$result = "UFA1;v=1.0.0;ts=$ts;os=win;st=$script:ScanStatus;inst=$inst;ver=$verToken;fixed=$fixed;trace=$traceToken;rec=$rec;n=$script:InstallCount"
if ($result.Length -gt $MaxLength) {
    $result = "UFA1;v=1.0.0;ts=$ts;os=win;st=partial;inst=$inst;ver=$verToken;fixed=$fixed;trace=none;rec=unknown;n=$script:InstallCount"
}

try {
    switch ($Rmm) {
        datto {
            if ($MaxLength -gt 255) { throw 'Datto UDF limit is 255' }
            # Datto owns HKLM:\SOFTWARE\CentraStage. Do not create the key if missing.
            if (-not (Test-Path -LiteralPath 'HKLM:\SOFTWARE\CentraStage')) {
                throw 'Datto registry key HKLM:\SOFTWARE\CentraStage is not present'
            }
            New-ItemProperty -Path 'HKLM:\SOFTWARE\CentraStage' -Name "Custom$Udf" -PropertyType String -Value $result -Force -ErrorAction Stop | Out-Null
        }
        ninjaone { Ninja-Property-Set $Field $result | Out-Null }
        syncro {
            if (-not $env:SyncroModule) { throw 'Syncro module path (SyncroModule) is not set' }
            Import-Module $env:SyncroModule -ErrorAction Stop
            if (-not (Get-Command -Name Set-Asset-Field -ErrorAction SilentlyContinue)) {
                throw 'Syncro module does not expose Set-Asset-Field'
            }
            Set-Asset-Field -Name $Field -Value $result | Out-Null
        }
        superops {
            if (-not (Get-Command Send-CustomField -ErrorAction SilentlyContinue)) {
                $moduleVariable = Get-Variable -Name SuperOpsModule -ErrorAction SilentlyContinue
                if (-not $moduleVariable) { throw 'SuperOps module variable is unavailable' }
                Import-Module $moduleVariable.Value -ErrorAction Stop
            }
            Send-CustomField -CustomFieldName $Field -Value $result | Out-Null
        }
        default { }
    }
} catch {
    Write-PartialStatus
    $result = "UFA1;v=1.0.0;ts=$ts;os=win;st=$script:ScanStatus;inst=$inst;ver=$verToken;fixed=$fixed;trace=$traceToken;rec=unknown;n=$script:InstallCount"
}

Write-Output $result
