#Requires -Version 5.1
<#
.SYNOPSIS
    Yharnam background helper: feeds the widgets that Rainmeter can't measure on its own.

.DESCRIPTION
    Once a second, and writing only when something changes:

    Blood Echoes (time at your desk)
      One echo per second while you are using the PC. No keyboard or mouse input for -IdleMinutes
      pauses the count. Sleep, restart or shutdown is death: the echoes are lost. Survives the
      widgets reloading. A reset.ini file in -DataDir drops them on request.
        <DataDir>\echoes.txt      three lines: echoes, active seconds, state (active / idle)

    Now playing (the item box)
      Whatever Windows' media controls report: Spotify, browsers, media players.
        <DataDir>\nowplaying.txt  five lines: state, title, artist, album, cover image path
        <DataDir>\cover-<id>.png  the current cover art (or .jpg)

    Started hidden by the Hunter Status and Echoes skins. Only one copy runs at a time, and it exits
    on its own when Rainmeter is no longer running.

.EXAMPLE
    powershell -File YharnamHelper.ps1 -DataDir "$env:TEMP\yharnam" -Once
#>
param(
    [Parameter(Mandatory = $true)][string]$DataDir,
    [double]$IdleMinutes = 5,
    [int]$IntervalMs = 1000,
    [switch]$Once
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding $false
New-Item -ItemType Directory -Force -Path $DataDir | Out-Null

# ------------------------------------------------------------------ single instance
$mutex = New-Object System.Threading.Mutex($false, 'Local\YharnamHelper')
if (-not $Once) {
    $owned = $false
    try { $owned = $mutex.WaitOne(3000) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
    if (-not $owned) { exit 0 }
}

function Write-Atomic([string]$path, [string]$text) {
    $temp = "$path.tmp"
    [IO.File]::WriteAllText($temp, $text, $utf8)
    # [NullString] keeps PowerShell from passing "" (an invalid backup path) instead of null.
    if (Test-Path -LiteralPath $path) { [IO.File]::Replace($temp, $path, [NullString]::Value) }
    else { [IO.File]::Move($temp, $path) }
}

# ------------------------------------------------------------------ blood echoes: idle time and death
Add-Type -Namespace YharnamHelper -Name Input -MemberDefinition @'
[StructLayout(LayoutKind.Sequential)]
public struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
[DllImport("user32.dll")]
private static extern bool GetLastInputInfo(ref LASTINPUTINFO info);
public static double IdleSeconds() {
    LASTINPUTINFO info = new LASTINPUTINFO();
    info.cbSize = (uint)Marshal.SizeOf(typeof(LASTINPUTINFO));
    if (!GetLastInputInfo(ref info)) return 0;
    return unchecked((uint)Environment.TickCount - info.dwTime) / 1000.0;
}
'@

$echoFile = Join-Path $DataDir 'echoes.txt'
$stateFile = Join-Path $DataDir 'echoes-state.txt'
$resetFile = Join-Path $DataDir 'reset.ini'
$deathGap = 120   # seconds without a tick (sleep, shutdown) that count as death
$bootId = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToUniversalTime().ToString('o')
$active = 0.0

# Pick up where the last helper left off, unless Windows restarted or slept in between.
if (Test-Path -LiteralPath $stateFile) {
    try {
        $saved = [IO.File]::ReadAllText($stateFile) -split '\|'
        $gap = ([DateTime]::UtcNow - [DateTime]::Parse($saved[2], $null, [Globalization.DateTimeStyles]::RoundtripKind)).TotalSeconds
        if ($saved[1] -eq $bootId -and $gap -ge 0 -and $gap -lt $deathGap) {
            $active = [double]::Parse($saved[0], [Globalization.CultureInfo]::InvariantCulture)
        }
    } catch { }
}
$lastTick = [DateTime]::UtcNow
$echoWritten = $null

function Update-Echoes {
    $now = [DateTime]::UtcNow
    $dt = ($now - $script:lastTick).TotalSeconds
    $script:lastTick = $now
    $state = 'idle'
    if ($dt -ge $deathGap) {
        $script:active = 0.0                                   # woke from sleep: you died
    } elseif ($dt -gt 0 -and [YharnamHelper.Input]::IdleSeconds() -lt $IdleMinutes * 60) {
        $script:active += [Math]::Min($dt, 5)
        $state = 'active'
    }
    if (Test-Path -LiteralPath $resetFile) {
        $script:active = 0.0
        Remove-Item -LiteralPath $resetFile -Force
    }
    $echoes = [Math]::Floor($script:active)
    $line = "$echoes|$state"
    if ($line -ne $script:echoWritten) {
        Write-Atomic $echoFile ("{0}`n{1}`n{2}" -f $echoes, [Math]::Floor($script:active), $state)
        $script:echoWritten = $line
    }
    $inv = [Globalization.CultureInfo]::InvariantCulture
    [IO.File]::WriteAllText($stateFile, ('{0}|{1}|{2}' -f $script:active.ToString($inv), $bootId, $now.ToString('o')), $utf8)
}

# ------------------------------------------------------------------ now playing: WinRT media controls
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType = WindowsRuntime]
$null = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties, Windows.Media.Control, ContentType = WindowsRuntime]
$null = [Windows.Storage.Streams.IRandomAccessStreamWithContentType, Windows.Storage.Streams, ContentType = WindowsRuntime]

$asTaskGeneric = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
} | Select-Object -First 1

function Wait-Async($operation, [Type]$resultType) {
    $task = $asTaskGeneric.MakeGenericMethod($resultType).Invoke($null, @($operation))
    if (-not $task.Wait(5000)) { throw 'Timed out waiting for Windows media controls.' }
    return $task.Result
}

$md5 = [System.Security.Cryptography.MD5]::Create()
# PowerShell sees WinRT streams as plain COM objects and can't pick this overload itself, so call it directly.
$asStreamForRead = [System.IO.WindowsRuntimeStreamExtensions].GetMethod('AsStreamForRead', [Type[]]@([Windows.Storage.Streams.IInputStream]))
$dispose = [System.IDisposable].GetMethod('Dispose')

function Get-CoverBytes($thumbnail) {
    if ($null -eq $thumbnail) { return $null }
    $stream = Wait-Async ($thumbnail.OpenReadAsync()) ([Windows.Storage.Streams.IRandomAccessStreamWithContentType])
    try {
        $net = $asStreamForRead.Invoke($null, @($stream))
        $buffer = New-Object System.IO.MemoryStream
        $net.CopyTo($buffer)
        $net.Dispose()
        $bytes = $buffer.ToArray()
        $ext = if ($bytes.Length -gt 3 -and $bytes[0] -eq 0x89 -and $bytes[1] -eq 0x50) { 'png' } else { 'jpg' }
        return @{ Bytes = $bytes; Ext = $ext }
    } finally { try { [void]$dispose.Invoke($stream, $null) } catch { } }
}

function Clear-Field($value) {
    if ($null -eq $value) { return '' }
    return ([string]$value -replace '[\r\n\t]+', ' ').Trim()
}

function Remove-OldCovers([string]$keep) {
    Get-ChildItem -LiteralPath $DataDir -Filter 'cover-*' -File -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -ne $keep } |
        ForEach-Object { try { Remove-Item -LiteralPath $_.FullName -Force } catch { } }
}

$manager = Wait-Async ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager]::RequestAsync()) ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager])
$mediaWritten = $null
$trackKey = ''
$coverPath = ''
$coverHash = ''
$coverChecks = 0

function Update-NowPlaying {
    $state = 'None'; $title = ''; $artist = ''; $album = ''
    $session = $manager.GetCurrentSession()
    if ($null -ne $session) {
        $state = [string]$session.GetPlaybackInfo().PlaybackStatus
        $props = Wait-Async ($session.TryGetMediaPropertiesAsync()) ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties])
        $title = Clear-Field $props.Title
        $artist = Clear-Field $props.Artist
        $album = Clear-Field $props.AlbumTitle

        # Players often update the cover a moment after the title, so look again for a few ticks.
        $key = "$($session.SourceAppUserModelId)|$title|$artist|$album"
        if ($key -ne $script:trackKey) { $script:trackKey = $key; $script:coverChecks = 4 }
        if ($script:coverChecks -gt 0) {
            $script:coverChecks--
            $cover = Get-CoverBytes $props.Thumbnail
            if ($cover -and $cover.Bytes.Length -gt 0) {
                $hash = ([BitConverter]::ToString($md5.ComputeHash($cover.Bytes)) -replace '-', '').Substring(0, 12)
                if ($hash -ne $script:coverHash) {
                    $script:coverHash = $hash
                    $script:coverPath = Join-Path $DataDir "cover-$hash.$($cover.Ext)"
                    [IO.File]::WriteAllBytes($script:coverPath, $cover.Bytes)
                    Remove-OldCovers $script:coverPath
                }
            } elseif ($script:coverChecks -eq 0) {
                $script:coverPath = ''; $script:coverHash = ''
            }
        }
    } else {
        $script:trackKey = ''; $script:coverPath = ''; $script:coverHash = ''
    }

    $fields = @($state, $title, $artist, $album, $script:coverPath)
    $line = $fields -join '|'
    if ($line -ne $script:mediaWritten) {
        Write-Atomic (Join-Path $DataDir 'nowplaying.txt') ($fields -join "`n")
        $script:mediaWritten = $line
    }
}

# ------------------------------------------------------------------ main loop
$tick = 0
while ($true) {
    # Each part fails on its own: a player closing mid-read must not stop the echoes, and vice versa.
    try { Update-Echoes } catch { }
    try { Update-NowPlaying } catch { }

    if ($Once) { break }
    $tick++
    if ($tick % 10 -eq 0 -and -not (Get-Process -Name Rainmeter -ErrorAction SilentlyContinue)) { break }
    Start-Sleep -Milliseconds $IntervalMs
}

if (-not $Once) { $mutex.ReleaseMutex() }
