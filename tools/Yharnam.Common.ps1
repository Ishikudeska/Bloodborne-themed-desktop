# Shared paths and helpers for install.ps1 / uninstall.ps1. Dot-source this file.

$YharnamRoot   = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path (Join-Path $YharnamRoot 'install.ps1'))) { $YharnamRoot = $PSScriptRoot }
$YharnamHome   = Join-Path $env:LOCALAPPDATA 'Yharnam'
$YharnamAssets = Join-Path $YharnamHome 'assets'
$YharnamCursors = Join-Path $YharnamHome 'cursors'
$YharnamWindhawk = Join-Path $YharnamHome 'windhawk'
$YharnamBackup = Join-Path $YharnamHome 'backup\original'
$Utf8NoBom     = New-Object System.Text.UTF8Encoding $false

$RainmeterExe  = Join-Path $env:ProgramFiles 'Rainmeter\Rainmeter.exe'
$RainmeterData = Join-Path $env:APPDATA 'Rainmeter'
$WindhawkExe   = Join-Path $env:ProgramFiles 'Windhawk\windhawk.exe'
$FlowExe       = Join-Path $env:LOCALAPPDATA 'FlowLauncher\Flow.Launcher.exe'
$FlowData      = Join-Path $env:APPDATA 'FlowLauncher'
$FlowSettings  = Join-Path $FlowData 'Settings\Settings.json'

$YharnamConfigs = 'Pool', 'Status', 'Moon', 'Workshop', 'Echoes', 'Clock', 'Whispers'

# Font file in fonts\ -> installed file name and registry display name.
# Only files present in fonts\ are installed; the rest are listed so uninstall -Purge removes earlier installs.
$YharnamFonts = [ordered]@{
    'Fleshandblood-MVA5x.ttf'            = @('Fleshandblood-MVA5x.ttf', 'fleshandblood (TrueType)')
    'BIZUDPMincho-Bold.ttf'              = @('BIZUDPMincho-Bold.ttf', 'BIZ UDPMincho Bold (TrueType)')
    'Cinzel[wght].ttf'                   = @('Cinzel-VF.ttf', 'Cinzel (TrueType)')
    'CinzelDecorative-Regular.ttf'       = @('CinzelDecorative-Regular.ttf', 'Cinzel Decorative Regular (TrueType)')
    'CinzelDecorative-Bold.ttf'          = @('CinzelDecorative-Bold.ttf', 'Cinzel Decorative Bold (TrueType)')
    'CormorantGaramond[wght].ttf'        = @('CormorantGaramond-VF.ttf', 'Cormorant Garamond (TrueType)')
    'CormorantGaramond-Italic[wght].ttf' = @('CormorantGaramond-Italic-VF.ttf', 'Cormorant Garamond Italic (TrueType)')
    'LibreBaskerville[wght].ttf'         = @('LibreBaskerville-VF.ttf', 'Libre Baskerville (TrueType)')
    'LibreBaskerville-Italic[wght].ttf'  = @('LibreBaskerville-Italic-VF.ttf', 'Libre Baskerville Italic (TrueType)')
}

# Windows cursor role -> file in assets\cursors. Order matters for the scheme string.
$YharnamCursorMap = [ordered]@{
    Arrow = 'arrow.cur'; Help = 'help.cur'; AppStarting = 'working.ani'; Wait = 'busy.ani'
    Crosshair = 'precision.cur'; IBeam = 'text.cur'; NWPen = 'handwriting.cur'; No = 'unavailable.cur'
    SizeNS = 'vert.cur'; SizeWE = 'horz.cur'; SizeNWSE = 'dgn1.cur'; SizeNESW = 'dgn2.cur'
    SizeAll = 'move.cur'; UpArrow = 'alternate.cur'; Hand = 'link.cur'; Pin = 'pin.cur'; Person = 'person.cur'
}

# Every HKCU value the installer may change. Backed up once, restored by uninstall.ps1.
$YharnamRegValues = @(
    @{ Key = 'Software\Microsoft\Windows\DWM'; Names = @('AccentColor', 'AccentColorInactive', 'ColorizationColor', 'ColorizationAfterglow', 'ColorPrevalence') }
    @{ Key = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'; Names = @('AccentPalette', 'AccentColorMenu', 'StartColorMenu') }
    @{ Key = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; Names = @('AppsUseLightTheme', 'SystemUsesLightTheme') }
    @{ Key = 'Control Panel\Desktop'; Names = @('AutoColorization') }
    @{ Key = 'Control Panel\Cursors'; Names = @('', 'Scheme Source') + @($YharnamCursorMap.Keys) }
)

function Write-Step([string]$text) { Write-Host ''; Write-Host "== $text" -ForegroundColor Red }
function Write-Info([string]$text) { Write-Host "   $text" -ForegroundColor Gray }
function Write-Note([string]$text) { Write-Host "   ! $text" -ForegroundColor Yellow }

if (-not ('Yharnam.Native' -as [type])) {
    Add-Type -Namespace Yharnam -Name Native -MemberDefinition @'
[DllImport("user32.dll", SetLastError = true)]
public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);
[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
[DllImport("gdi32.dll", CharSet = CharSet.Unicode)]
public static extern int AddFontResource(string lpFileName);
[DllImport("gdi32.dll", CharSet = CharSet.Unicode)]
public static extern bool RemoveFontResource(string lpFileName);
'@
}

function Send-Broadcast([uint32]$message, [string]$area) {
    $result = [UIntPtr]::Zero
    [void][Yharnam.Native]::SendMessageTimeout([IntPtr]0xffff, $message, [UIntPtr]::Zero, $area, 2, 3000, [ref]$result)
}
function Send-SettingChange([string]$area) { Send-Broadcast 0x1A $area }
function Update-SystemCursors { [void][Yharnam.Native]::SystemParametersInfo(0x57, 0, [IntPtr]::Zero, 0x03) }

function ConvertTo-DWord([int64]$value) { [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$value), 0) }

function Get-RegSnapshot {
    $out = New-Object System.Collections.ArrayList
    foreach ($group in $YharnamRegValues) {
        $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($group.Key)
        foreach ($name in $group.Names) {
            $entry = [ordered]@{ Key = $group.Key; Name = $name; Exists = $false; Kind = $null; Value = $null }
            if ($key -and ($key.GetValueNames() -contains $name)) {
                $kind = $key.GetValueKind($name)
                $value = $key.GetValue($name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                switch ($kind) {
                    'Binary' { $value = [Convert]::ToBase64String([byte[]]$value) }
                    'DWord'  { $value = [int64][BitConverter]::ToUInt32([BitConverter]::GetBytes([int32]$value), 0) }
                    default  { $value = [string]$value }
                }
                $entry.Exists = $true; $entry.Kind = [string]$kind; $entry.Value = $value
            }
            [void]$out.Add([pscustomobject]$entry)
        }
        if ($key) { $key.Close() }
    }
    return , $out.ToArray()
}

function Restore-RegSnapshot($snapshot) {
    foreach ($e in $snapshot) {
        $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($e.Key)
        try {
            if (-not $e.Exists) { $key.DeleteValue($e.Name, $false); continue }
            switch ($e.Kind) {
                'Binary'       { $key.SetValue($e.Name, [Convert]::FromBase64String($e.Value), [Microsoft.Win32.RegistryValueKind]::Binary) }
                'DWord'        { $key.SetValue($e.Name, (ConvertTo-DWord $e.Value), [Microsoft.Win32.RegistryValueKind]::DWord) }
                'ExpandString' { $key.SetValue($e.Name, [string]$e.Value, [Microsoft.Win32.RegistryValueKind]::ExpandString) }
                default        { $key.SetValue($e.Name, [string]$e.Value, [Microsoft.Win32.RegistryValueKind]::String) }
            }
        } finally { $key.Close() }
    }
}

function Set-RegValue([string]$subKey, [string]$name, $value, [Microsoft.Win32.RegistryValueKind]$kind) {
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($subKey)
    try { $key.SetValue($name, $value, $kind) } finally { $key.Close() }
}

function Set-JsonProperty($object, [string]$name, $value) {
    if ($object.PSObject.Properties[$name]) { $object.$name = $value }
    else { $object | Add-Member -NotePropertyName $name -NotePropertyValue $value }
}

function Write-JsonFile([string]$path, $object) {
    $json = $object | ConvertTo-Json -Depth 32
    [IO.File]::WriteAllText($path, $json, $Utf8NoBom)
}

# Copies a file into the original-state backup the first time it is touched, and records where it came from.
function Backup-FileOnce([string]$path) {
    $index = Join-Path $YharnamBackup 'files.json'
    $entries = @()
    if (Test-Path -LiteralPath $index) { $entries = @(Get-Content -LiteralPath $index -Raw | ConvertFrom-Json) }
    if ($entries | Where-Object { $_.Source -eq $path }) { return }
    New-Item -ItemType Directory -Force -Path $YharnamBackup | Out-Null
    $exists = Test-Path -LiteralPath $path
    $copy = $null
    if ($exists) {
        $copy = 'file-{0}-{1}' -f ($entries.Count + 1), (Split-Path $path -Leaf)
        Copy-Item -LiteralPath $path -Destination (Join-Path $YharnamBackup $copy) -Force
    }
    $entries += [pscustomobject]@{ Source = $path; Existed = $exists; Copy = $copy }
    Write-JsonFile $index $entries
}

function Get-TerminalSettingsPaths {
    @(
        (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'),
        (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\settings.json')
    ) | Where-Object { Test-Path -LiteralPath $_ }
}

function Get-RainmeterSkinsPath {
    $path = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Rainmeter\Skins'
    $ini = Join-Path $RainmeterData 'Rainmeter.ini'
    if (Test-Path -LiteralPath $ini) {
        $match = Select-String -LiteralPath $ini -Pattern '^\s*SkinPath\s*=\s*(.+?)\s*$' | Select-Object -First 1
        if ($match) { $path = $match.Matches[0].Groups[1].Value }
    }
    return $path.TrimEnd('\')
}
