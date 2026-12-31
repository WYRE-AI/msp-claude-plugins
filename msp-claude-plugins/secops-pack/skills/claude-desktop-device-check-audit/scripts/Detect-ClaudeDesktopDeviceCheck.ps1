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
    [ValidatePattern('^[A-Za-z][A-Za-z0-9_]{0,63}$')][string]$Field = 'ClaudeDesktopDeviceCheck',
    [ValidateRange(1, 30)][int]$Udf = 30,
    [ValidateRange(120, 65535)][int]$MaxLength = 255
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'
$script:ScanStatus = 'ok'
$script:InstallCount = 0
$script:VersionedInstalls = 0
$script:MissingInstallVersion = $false
$script:Versions = New-Object System.Collections.Generic.List[string]
$script:SawInvalidVersion = $false
$script:Traces = New-Object 'System.Collections.Generic.HashSet[string]'
$script:InspectedRoots = New-Object 'System.Collections.Generic.HashSet[string]'
$script:VersionPattern = '^[0-9A-Za-z.+-]{1,32}$'
$script:AsarByteCap = 64 * 1024 * 1024
$script:AsarTimeMs = 15000
$script:BinMaxDepth = 6
$script:NupkgMaxDepth = 3
$script:AsarMaxDepth = 6
$script:AsarFileLimit = 5
$script:ExpectedRoots = New-Object System.Collections.Generic.List[string]

function Write-PartialStatus { $script:ScanStatus = 'partial' }

function Get-ValidatedVersionText {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return $null }
    $raw = $Text.Trim()
    if ($raw.IndexOfAny([char[]]@("`n", "`r")) -ge 0) {
        $script:SawInvalidVersion = $true
        Write-PartialStatus
        return $null
    }
    if ($raw -match $script:VersionPattern) { return $raw }
    $script:SawInvalidVersion = $true
    Write-PartialStatus
    return $null
}

function ConvertTo-VersionObject {
    param([string]$Text)
    $safe = Get-ValidatedVersionText $Text
    if (-not $safe) { return $null }
    if ($safe -notmatch '^(\d+)(?:\.(\d+))?(?:\.(\d+))?') { return $null }
    $a = [int]$Matches[1]
    $b = if ($Matches[2]) { [int]$Matches[2] } else { 0 }
    $c = if ($Matches[3]) { [int]$Matches[3] } else { 0 }
    return [pscustomobject]@{ Text = $safe; A = $a; B = $b; C = $c }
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

function Test-PathComponentsSafe {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    try {
        $full = [System.IO.Path]::GetFullPath($Path)
    } catch {
        Write-PartialStatus
        return $false
    }
    $current = $full
    while ($current) {
        try {
            if (Test-Path -LiteralPath $current) {
                $item = Get-Item -LiteralPath $current -Force -ErrorAction Stop
                if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                    Write-PartialStatus
                    return $false
                }
            }
        } catch {
            Write-PartialStatus
            return $false
        }
        $parent = [System.IO.Path]::GetDirectoryName($current)
        if ([string]::IsNullOrEmpty($parent) -or ($parent -eq $current)) { break }
        $current = $parent
    }
    return $true
}

function Test-RegularFile {
    param([string]$Path)
    if (-not (Test-PathComponentsSafe $Path)) { return $false }
    try {
        if (-not (Test-Path -LiteralPath $Path)) { return $false }
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        if ($item -isnot [System.IO.FileInfo]) { return $false }
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            Write-PartialStatus
            return $false
        }
        return $true
    } catch {
        Write-PartialStatus
        return $false
    }
}

function Test-InsideExpectedRoot {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    # String prefix check first. Do not probe the filesystem (or follow a
    # registry-sourced path) until the path is under an expected root.
    try {
        $full = [System.IO.Path]::GetFullPath($Path).TrimEnd('\')
    } catch {
        Write-PartialStatus
        return $false
    }
    $inside = $false
    foreach ($root in $script:ExpectedRoots) {
        if ([string]::IsNullOrWhiteSpace($root)) { continue }
        try {
            $rootFull = [System.IO.Path]::GetFullPath($root).TrimEnd('\')
        } catch {
            continue
        }
        if ($full.Equals($rootFull, [StringComparison]::OrdinalIgnoreCase)) { $inside = $true; break }
        $prefix = $rootFull + '\'
        if ($full.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { $inside = $true; break }
    }
    if (-not $inside) { return $false }
    if (-not (Test-PathComponentsSafe $Path)) { return $false }
    return $true
}

function Get-BoundedChildren {
    param(
        [string]$Root,
        [int]$MaxDepth
    )
    $found = New-Object System.Collections.Generic.List[object]
    if (-not (Test-Path -LiteralPath $Root)) { return $found }
    if (-not (Test-PathComponentsSafe $Root)) { return $found }
    $queue = New-Object System.Collections.Queue
    $queue.Enqueue(@{ Path = $Root; Depth = 0 })
    while ($queue.Count -gt 0) {
        $cur = $queue.Dequeue()
        if (-not (Test-PathComponentsSafe $cur.Path)) { continue }
        try {
            $item = Get-Item -LiteralPath $cur.Path -Force -ErrorAction Stop
        } catch {
            Write-PartialStatus
            continue
        }
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            Write-PartialStatus
            continue
        }
        try {
            $children = @(Get-ChildItem -LiteralPath $cur.Path -Force -ErrorAction Stop)
        } catch {
            Write-PartialStatus
            continue
        }
        foreach ($child in $children) {
            if ($child.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                Write-PartialStatus
                continue
            }
            if ($child.PSIsContainer) {
                if ($cur.Depth + 1 -le $MaxDepth) {
                    $queue.Enqueue(@{ Path = $child.FullName; Depth = ($cur.Depth + 1) })
                } else {
                    Write-PartialStatus
                }
            } else {
                [void]$found.Add($child)
            }
        }
    }
    return $found
}

function Test-AsarIndicators {
    param([string]$AsarPath)
    if (-not (Test-RegularFile $AsarPath)) { return }
    $stream = $null
    try {
        $info = Get-Item -LiteralPath $AsarPath -Force -ErrorAction Stop
        if ($info.Length -gt $script:AsarByteCap) { Write-PartialStatus }
        $stream = [System.IO.File]::Open($AsarPath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
        $watch = [Diagnostics.Stopwatch]::StartNew()
        $buffer = New-Object byte[] (1024 * 1024)
        $carry = New-Object byte[] 0
        $needles = @('umber-finch', 'umberFinch', 'sendUmberFinch', 'umberFinchAsk', '4002574122')
        $maxNeedle = ($needles | ForEach-Object { $_.Length } | Measure-Object -Maximum).Maximum
        $latin1 = [Text.Encoding]::GetEncoding(28591)
        $foundUmber = $false
        $foundGate = $false
        $readTotal = 0
        while ($readTotal -lt $script:AsarByteCap) {
            if ($watch.ElapsedMilliseconds -ge $script:AsarTimeMs) {
                Write-PartialStatus
                break
            }
            $toRead = [Math]::Min($buffer.Length, $script:AsarByteCap - $readTotal)
            $n = $stream.Read($buffer, 0, $toRead)
            if ($n -le 0) { break }
            $readTotal += $n
            $chunk = New-Object byte[] ($carry.Length + $n)
            [Array]::Copy($carry, 0, $chunk, 0, $carry.Length)
            [Array]::Copy($buffer, 0, $chunk, $carry.Length, $n)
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
        if ($readTotal -ge $script:AsarByteCap -and $stream.ReadByte() -ge 0) {
            Write-PartialStatus
        }
        if ($watch.ElapsedMilliseconds -ge $script:AsarTimeMs) { Write-PartialStatus }
    } catch {
        Write-PartialStatus
    } finally {
        if ($stream) { $stream.Dispose() }
    }
}

function Get-VersionFromRoot {
    param([string]$Root)
    $candidates = New-Object System.Collections.Generic.List[string]
    try {
        $dirs = @(Get-ChildItem -LiteralPath $Root -Directory -Force -ErrorAction Stop)
        foreach ($dir in $dirs) {
            if ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                Write-PartialStatus
                continue
            }
            if ($dir.Name -match '^app-(\d+(?:\.\d+){1,3})$') { $candidates.Add($Matches[1]) }
        }
        foreach ($exeRel in @('Claude.exe', 'app\Claude.exe')) {
            $exe = Join-Path $Root $exeRel
            if (-not (Test-RegularFile $exe)) { continue }
            $info = [Diagnostics.FileVersionInfo]::GetVersionInfo($exe)
            $pv = $info.ProductVersion
            if ($pv) { $candidates.Add(($pv -split '[+\s]')[0]) }
            $fv = $info.FileVersion
            if ($fv) { $candidates.Add(($fv -split '[+\s]')[0]) }
        }
        # Squirrel update packages live under packages\; scanning the whole
        # install root to depth 3 marks partial on app.asar.unpacked trees.
        $packagesRoot = Join-Path $Root 'packages'
        foreach ($file in (Get-BoundedChildren -Root $packagesRoot -MaxDepth $script:NupkgMaxDepth)) {
            if ($file.Name -match '^AnthropicClaude-(\d+(?:\.\d+){1,3})-full\.nupkg$') {
                $candidates.Add($Matches[1])
            }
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
    if (-not (Test-InsideExpectedRoot $Root)) { return }
    if (-not (Test-PathComponentsSafe $Root)) { return }
    try {
        $full = [System.IO.Path]::GetFullPath($Root).TrimEnd('\')
    } catch {
        Write-PartialStatus
        return
    }
    if (-not $script:InspectedRoots.Add($full)) { return }
    $script:InstallCount++
    $ver = Get-VersionFromRoot $full
    if ($null -ne $ver) {
        $script:Versions.Add($ver.Text)
        $script:VersionedInstalls++
    } else {
        $script:MissingInstallVersion = $true
    }
    $asarSeen = 0
    foreach ($file in (Get-BoundedChildren -Root $full -MaxDepth $script:BinMaxDepth)) {
        if ($file.Name -eq 'umber-finch.bin' -and (Test-RegularFile $file.FullName)) {
            [void]$script:Traces.Add('bin')
        }
        if ($file.Name -eq 'app.asar' -and $asarSeen -lt $script:AsarFileLimit) {
            $asarSeen++
            Test-AsarIndicators $file.FullName
        } elseif ($file.Name -eq 'app.asar' -and $asarSeen -ge $script:AsarFileLimit) {
            Write-PartialStatus
        }
    }
}

function Get-UserProfileRoots {
    param([switch]$IncludeProfileList)
    $roots = New-Object 'System.Collections.Generic.HashSet[string]'
    if ($env:USERPROFILE -and (Test-PathComponentsSafe $env:USERPROFILE)) {
        [void]$roots.Add($env:USERPROFILE)
    }
    if (-not $IncludeProfileList) { return $roots }
    try {
        foreach ($key in Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList' -ErrorAction Stop) {
            if ($key.PSChildName -notmatch '^S-1-(5-21|12-1)-[0-9-]+(\.bak)?$') { continue }
            $path = [Environment]::ExpandEnvironmentVariables((Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction Stop).ProfileImagePath)
            if ($path -and (Test-Path -LiteralPath $path) -and (Test-PathComponentsSafe $path)) {
                [void]$roots.Add($path)
            } elseif ($path) {
                Write-PartialStatus
            }
        }
    } catch {
        Write-PartialStatus
    }
    return $roots
}

function Add-ExpectedRoot {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return }
    if (-not $script:ExpectedRoots.Contains($Path)) { $script:ExpectedRoots.Add($Path) }
}

# Expected install roots first (Program Files, then current-user LOCALAPPDATA).
# ProfileList registry enumeration happens only after those roots are checked.
foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
    if ($base) {
        Add-ExpectedRoot (Join-Path $base 'AnthropicClaude')
        Add-ExpectedRoot (Join-Path $base 'Anthropic')
    }
}
foreach ($profile in (Get-UserProfileRoots)) {
    Add-ExpectedRoot (Join-Path $profile 'AppData\Local\AnthropicClaude')
}
foreach ($root in @($script:ExpectedRoots)) {
    Inspect-InstallRoot $root
}
foreach ($profile in (Get-UserProfileRoots -IncludeProfileList)) {
    $candidate = Join-Path $profile 'AppData\Local\AnthropicClaude'
    Add-ExpectedRoot $candidate
    Inspect-InstallRoot $candidate
}

$uninstallPaths = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
try {
    foreach ($hive in @(Get-ChildItem 'Registry::HKEY_USERS' -ErrorAction Stop)) {
        $key = "Registry::$($hive.Name)\Software\Microsoft\Windows\CurrentVersion\Uninstall"
        if (Test-Path -LiteralPath $key -ErrorAction Stop) { $uninstallPaths += "$key\*" }
    }
} catch {
    Write-PartialStatus
}

foreach ($pattern in $uninstallPaths) {
    try {
        $props = @(Get-ItemProperty $pattern -ErrorAction Stop)
        foreach ($entry in $props) {
            $name = ''
            $publisher = ''
            $loc = ''
            $verText = ''
            if ($entry.PSObject.Properties['DisplayName']) { $name = [string]$entry.DisplayName }
            if ($entry.PSObject.Properties['Publisher']) { $publisher = [string]$entry.Publisher }
            if ($entry.PSObject.Properties['InstallLocation']) { $loc = [string]$entry.InstallLocation }
            if ($entry.PSObject.Properties['DisplayVersion']) { $verText = [string]$entry.DisplayVersion }
            if ($name -notmatch '^Claude(\s|$)') { continue }
            if ($publisher -and $publisher -notmatch 'Anthropic') { continue }
            if ($loc) {
                $trimmed = $loc.TrimEnd('\')
                if (Test-InsideExpectedRoot $trimmed) {
                    Inspect-InstallRoot $trimmed
                } else {
                    $script:InstallCount = [Math]::Max($script:InstallCount, 1)
                    Write-PartialStatus
                    if ($verText) {
                        $v = ConvertTo-VersionObject $verText
                        if ($null -ne $v) {
                            $script:Versions.Add($v.Text)
                            $script:VersionedInstalls++
                        } else {
                            $script:MissingInstallVersion = $true
                        }
                    } else {
                        $script:MissingInstallVersion = $true
                    }
                }
            } else {
                $script:InstallCount = [Math]::Max($script:InstallCount, 1)
                if ($script:InspectedRoots.Count -eq 0) { Write-PartialStatus }
                if ($verText) {
                    $v = ConvertTo-VersionObject $verText
                    if ($null -ne $v) {
                        $script:Versions.Add($v.Text)
                        $script:VersionedInstalls++
                    } else {
                        $script:MissingInstallVersion = $true
                    }
                } else {
                    $script:MissingInstallVersion = $true
                }
            }
        }
    } catch {
        Write-PartialStatus
    }
}

function Test-WindowsAppsInstallLocation {
    param([string]$Location)
    if ([string]::IsNullOrWhiteSpace($Location)) { return $false }
    if ([string]::IsNullOrWhiteSpace($env:ProgramFiles)) { return $false }
    try {
        $full = [System.IO.Path]::GetFullPath($Location).TrimEnd('\')
        $appsRoot = [System.IO.Path]::GetFullPath((Join-Path $env:ProgramFiles 'WindowsApps')).TrimEnd('\')
    } catch {
        return $false
    }
    $parent = [System.IO.Path]::GetDirectoryName($full)
    if (-not $parent) { return $false }
    return $parent.Equals($appsRoot, [StringComparison]::OrdinalIgnoreCase)
}

function Add-MsixPackageVersionFallback {
    param($Package)
    $pkgVer = [string]$Package.Version
    if ($pkgVer -match '^(\d+\.\d+\.\d+)') { $pkgVer = $Matches[1] }
    $v = ConvertTo-VersionObject $pkgVer
    if ($null -ne $v) {
        $script:Versions.Add($v.Text)
        $script:VersionedInstalls++
        return $true
    }
    return $false
}

function Add-MsixInstallLocation {
    param(
        $Package
    )
    $publisher = ''
    if ($Package.PSObject.Properties['Publisher']) { $publisher = [string]$Package.Publisher }
    if ($publisher -and $publisher -notmatch 'Anthropic|CN=Anthropic') {
        # Still count Claude-named packages from other publishers as partial.
        Write-PartialStatus
        return
    }
    $loc = [string]$Package.InstallLocation
    if ($loc -and (Test-WindowsAppsInstallLocation $loc)) {
        $beforeCount = $script:InstallCount
        $beforeVersioned = $script:VersionedInstalls
        $beforeMissing = $script:MissingInstallVersion
        Add-ExpectedRoot $loc.TrimEnd('\')
        Inspect-InstallRoot $loc.TrimEnd('\')
        # Prefer app\Claude.exe via Get-VersionFromRoot; fall back to package Version.
        if ($script:InstallCount -gt $beforeCount -and $script:VersionedInstalls -eq $beforeVersioned) {
            if (Add-MsixPackageVersionFallback $Package) {
                if (-not $beforeMissing) { $script:MissingInstallVersion = $false }
            }
        }
        return
    }
    if ($loc -and (Test-InsideExpectedRoot $loc)) {
        $beforeCount = $script:InstallCount
        $beforeVersioned = $script:VersionedInstalls
        $beforeMissing = $script:MissingInstallVersion
        Inspect-InstallRoot $loc
        if ($script:InstallCount -gt $beforeCount -and $script:VersionedInstalls -eq $beforeVersioned) {
            if (Add-MsixPackageVersionFallback $Package) {
                if (-not $beforeMissing) { $script:MissingInstallVersion = $false }
            }
        }
        return
    }
    Write-PartialStatus
}

try {
    $packages = @(Get-AppxPackage -AllUsers -ErrorAction Stop | Where-Object {
        ($_.Name -match 'Claude') -or ($_.PackageFullName -match 'Claude')
    })
    foreach ($pkg in $packages) {
        $before = $script:InstallCount
        Add-MsixInstallLocation $pkg
        if ($script:InstallCount -eq $before) {
            $script:InstallCount++
            $pkgVer = [string]$pkg.Version
            if ($pkgVer -match '^(\d+\.\d+\.\d+)') { $pkgVer = $Matches[1] }
            $v = ConvertTo-VersionObject $pkgVer
            if ($null -ne $v) {
                $script:Versions.Add($v.Text)
                $script:VersionedInstalls++
            } else {
                $script:MissingInstallVersion = $true
            }
        }
    }
} catch {
    try {
        Get-AppxPackage -ErrorAction Stop | Where-Object {
            ($_.Name -match 'Claude') -or ($_.PackageFullName -match 'Claude')
        } | ForEach-Object {
            $before = $script:InstallCount
            Add-MsixInstallLocation $_
            if ($script:InstallCount -eq $before) {
                $script:InstallCount++
                $pkgVer = [string]$_.Version
                if ($pkgVer -match '^(\d+\.\d+\.\d+)') { $pkgVer = $Matches[1] }
                $v = ConvertTo-VersionObject $pkgVer
                if ($null -ne $v) {
                    $script:Versions.Add($v.Text)
                    $script:VersionedInstalls++
                } else {
                    $script:MissingInstallVersion = $true
                }
            }
        }
    } catch {
        Write-PartialStatus
    }
}

$best = $null
$allFixed = $true
foreach ($text in $script:Versions) {
    $v = ConvertTo-VersionObject $text
    if ($null -eq $v) {
        $allFixed = $false
        continue
    }
    if ((Compare-VersionObjects $v $best) -gt 0) { $best = $v }
    if (-not (Test-IsFixedVersion $v)) { $allFixed = $false }
}
if ($script:SawInvalidVersion -or $script:MissingInstallVersion) { $allFixed = $false }
if ($script:InstallCount -gt 0 -and $script:VersionedInstalls -lt $script:InstallCount) { $allFixed = $false }

$inst = if ($script:InstallCount -gt 0) { 1 } else { 0 }
$verToken = if ($null -ne $best) { $best.Text } elseif ($script:SawInvalidVersion) { 'invalid' } else { 'none' }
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
    $fixed = if ($allFixed) { '1' } else { '0' }
    $traceToken = if ($script:Traces.Count -gt 0) { (($script:Traces | Sort-Object) -join ',') } else { 'none' }
    if (-not $allFixed -or $script:Traces.Count -gt 0) { $rec = 'update' }
    else { $rec = 'none' }
}

if ($script:ScanStatus -ne 'ok' -and $rec -eq 'none' -and $inst -eq 1) { $rec = 'unknown' }

$ts = [DateTime]::UtcNow.ToString("yyyyMMdd'T'HHmmss'Z'", [Globalization.CultureInfo]::InvariantCulture)
$result = "UFA1;v=1.0.0;ts=$ts;os=win;st=$script:ScanStatus;inst=$inst;ver=$verToken;fixed=$fixed;trace=$traceToken;rec=$rec;n=$script:InstallCount"
$fallback = "UFA1;v=1.0.0;ts=$ts;os=win;st=partial;inst=$inst;ver=$verToken;fixed=$fixed;trace=none;rec=unknown;n=$script:InstallCount"
if ($result.Length -gt $MaxLength) { $result = $fallback }
if ($result.Length -gt $MaxLength) {
    $result = "UFA1;v=1.0.0;ts=$ts;os=win;st=partial;inst=$inst;ver=invalid;fixed=na;trace=none;rec=unknown;n=$script:InstallCount"
}
if ($result.Length -gt $MaxLength) {
    $result = $result.Substring(0, $MaxLength)
}

function Test-AclNotUserWritable {
    param([string]$Path)
    try {
        $acl = Get-Acl -LiteralPath $Path -ErrorAction Stop
        # Local System, Administrators, TrustedInstaller (TRUSTEDINSTALLER service SID).
        $trustedSids = @(
            'S-1-5-18',
            'S-1-5-32-544',
            'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'
        )
        # Individual write rights only. Modify/FullControl include read bits and
        # would match ReadAndExecute ACEs under Program Files.
        $writeMask = [int]([IO.FileSystemRights]::Write -bor [IO.FileSystemRights]::Delete -bor [IO.FileSystemRights]::DeleteSubdirectoriesAndFiles -bor [IO.FileSystemRights]::ChangePermissions -bor [IO.FileSystemRights]::TakeOwnership)
        # GENERIC_WRITE and GENERIC_ALL (unmapped ACE bits)
        $writeMask = $writeMask -bor 0x40000000 -bor 0x10000000
        $ownerSid = $null
        try {
            $ownerSid = $acl.GetOwner([Security.Principal.SecurityIdentifier]).Value
        } catch {
            return $false
        }
        if ($trustedSids -notcontains $ownerSid) { return $false }
        foreach ($ace in $acl.Access) {
            if ($ace.AccessControlType -ne 'Allow') { continue }
            if (($ace.PropagationFlags -band [Security.AccessControl.PropagationFlags]::InheritOnly) -ne 0) { continue }
            $rights = [int]$ace.FileSystemRights
            if (($rights -band $writeMask) -eq 0) { continue }
            $sid = $null
            try { $sid = $ace.IdentityReference.Translate([Security.Principal.SecurityIdentifier]).Value } catch { return $false }
            if ($trustedSids -notcontains $sid) { return $false }
        }
        return $true
    } catch {
        return $false
    }
}

function Test-TrustedNinjaPropertySet {
    $cmd = Get-Command -Name 'Ninja-Property-Set' -ErrorAction SilentlyContinue
    if (-not $cmd) { return $false }
    $path = $null
    if ($cmd.CommandType -eq 'Application' -or $cmd.CommandType -eq 'ExternalScript') {
        $path = $cmd.Path
    } elseif ($cmd.Module -and $cmd.Module.Path) {
        $path = $cmd.Module.Path
    } elseif ($cmd.Path) {
        $path = $cmd.Path
    }
    if ([string]::IsNullOrWhiteSpace($path)) { return $false }
    if (-not (Test-PathComponentsSafe $path)) { return $false }
    if (-not (Test-Path -LiteralPath $path)) { return $false }
    try {
        $full = [System.IO.Path]::GetFullPath($path)
    } catch {
        return $false
    }
    $allowed = @()
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
        if ($base) {
            $allowed += (Join-Path $base 'NinjaRMMAgent')
            $allowed += (Join-Path $base 'WindowsPowerShell\Modules\NJCliPSh')
        }
    }
    $inside = $false
    foreach ($dir in $allowed) {
        $prefix = [System.IO.Path]::GetFullPath($dir).TrimEnd('\') + '\'
        if ($full.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { $inside = $true }
    }
    if (-not $inside) { return $false }
    if (-not (Test-AclNotUserWritable $full)) { return $false }
    $parent = [System.IO.Path]::GetDirectoryName($full)
    if (-not $parent -or -not (Test-AclNotUserWritable $parent)) { return $false }
    return $true
}

function Test-TrustedModulePath {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    if (-not (Test-RegularFile $Path)) { return $false }
    if (-not (Test-AclNotUserWritable $Path)) { return $false }
    $parent = [System.IO.Path]::GetDirectoryName($Path)
    if (-not $parent -or -not (Test-AclNotUserWritable $parent)) { return $false }
    return $true
}

try {
    switch ($Rmm) {
        datto {
            if ($MaxLength -gt 255) { throw 'Datto UDF limit is 255' }
            if (-not (Test-Path -LiteralPath 'HKLM:\SOFTWARE\CentraStage')) {
                throw 'Datto registry key HKLM:\SOFTWARE\CentraStage is not present'
            }
            New-ItemProperty -Path 'HKLM:\SOFTWARE\CentraStage' -Name "Custom$Udf" -PropertyType String -Value $result -Force -ErrorAction Stop | Out-Null
        }
        ninjaone {
            if (-not (Test-TrustedNinjaPropertySet)) {
                throw 'Ninja-Property-Set missing, outside the NinjaOne install dir, or user-writable'
            }
            Ninja-Property-Set $Field $result | Out-Null
        }
        syncro {
            if (-not $env:SyncroModule) { throw 'Syncro module path (SyncroModule) is not set' }
            if (-not (Test-TrustedModulePath $env:SyncroModule)) {
                throw 'Syncro module path is missing, a reparse point, or user-writable'
            }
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
                if (-not (Test-TrustedModulePath ([string]$moduleVariable.Value))) {
                    throw 'SuperOps module path is missing, a reparse point, or user-writable'
                }
                Import-Module $moduleVariable.Value -ErrorAction Stop
            }
            Send-CustomField -CustomFieldName $Field -Value $result | Out-Null
        }
        default { }
    }
} catch {
    Write-PartialStatus
    $result = "UFA1;v=1.0.0;ts=$ts;os=win;st=$script:ScanStatus;inst=$inst;ver=$verToken;fixed=$fixed;trace=$traceToken;rec=unknown;n=$script:InstallCount"
    if ($result.Length -gt $MaxLength) {
        $result = "UFA1;v=1.0.0;ts=$ts;os=win;st=partial;inst=$inst;ver=$verToken;fixed=$fixed;trace=none;rec=unknown;n=$script:InstallCount"
    }
    if ($result.Length -gt $MaxLength) {
        $result = "UFA1;v=1.0.0;ts=$ts;os=win;st=partial;inst=$inst;ver=invalid;fixed=na;trace=none;rec=unknown;n=$script:InstallCount"
    }
    if ($result.Length -gt $MaxLength) { $result = $result.Substring(0, $MaxLength) }
}

Write-Output $result
