#Requires -Version 5.1
<#
.SYNOPSIS
    Installs Yharnam, a Bloodborne-inspired rice for Windows 11.

.DESCRIPTION
    Taskbar, Start menu and notification center (Windhawk), desktop widgets (Rainmeter), launcher
    (Flow Launcher), Windows Terminal theme, cursors, fonts and accent colours.

    Your current settings are backed up to %LOCALAPPDATA%\Yharnam\backup\original the first time
    this runs. Run uninstall.ps1 to put them back.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\install.ps1
.EXAMPLE
    .\install.ps1 -SkipApps -SkipCursors
#>
[CmdletBinding()]
param(
    [switch]$SkipApps,
    [switch]$SkipFonts,
    [switch]$SkipCursors,
    [switch]$SkipColors,
    [switch]$SkipRainmeter,
    [switch]$SkipFlowLauncher,
    [switch]$SkipTerminal,
    [switch]$NoExplorerRestart
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'tools\Yharnam.Common.ps1')
$Root = $PSScriptRoot

Write-Host ''
Write-Host '   Y H A R N A M' -ForegroundColor Red
Write-Host '   a hunter must hunt' -ForegroundColor DarkGray

New-Item -ItemType Directory -Force -Path $YharnamHome, $YharnamAssets, $YharnamCursors, $YharnamWindhawk | Out-Null

# ------------------------------------------------------------------ backup (first run only)
Write-Step 'Backing up your current settings'
$regBackup = Join-Path $YharnamBackup 'registry.json'
if (Test-Path -LiteralPath $regBackup) {
    Write-Info "Original settings already saved in $YharnamBackup"
} else {
    New-Item -ItemType Directory -Force -Path $YharnamBackup | Out-Null
    Write-JsonFile $regBackup (Get-RegSnapshot)
    Write-Info "Saved to $YharnamBackup"
}

# ------------------------------------------------------------------ apps
if (-not $SkipApps) {
    Write-Step 'Installing tools (winget)'
    $apps = @(
        @{ Id = 'RamenSoftware.Windhawk';      Name = 'Windhawk';      Exe = $WindhawkExe },
        @{ Id = 'Rainmeter.Rainmeter';         Name = 'Rainmeter';     Exe = $RainmeterExe },
        @{ Id = 'Flow-Launcher.Flow-Launcher'; Name = 'Flow Launcher'; Exe = $FlowExe }
    )
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Note 'winget was not found. Install Windhawk, Rainmeter and Flow Launcher yourself, then re-run with -SkipApps.'
    } else {
        foreach ($app in $apps) {
            if (Test-Path -LiteralPath $app.Exe) { Write-Info "$($app.Name) is already installed"; continue }
            Write-Info "Installing $($app.Name)... (accept the Windows prompt if one appears)"
            & winget install --id $app.Id --exact --source winget --silent --accept-package-agreements --accept-source-agreements --disable-interactivity | Out-Host
            if (Test-Path -LiteralPath $app.Exe) { Write-Info "$($app.Name) installed" }
            else { Write-Note "$($app.Name) did not install (winget exit code $LASTEXITCODE). Install it manually and re-run." }
        }
    }
}

# ------------------------------------------------------------------ fonts
if (-not $SkipFonts) {
    Write-Step 'Installing fonts (for your user only)'
    $userFonts = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    New-Item -ItemType Directory -Force -Path $userFonts | Out-Null
    $fontKey = 'Software\Microsoft\Windows NT\CurrentVersion\Fonts'
    foreach ($src in $YharnamFonts.Keys) {
        # Fonts that can't be redistributed (like flesh and blood) are only installed if you put them in fonts\.
        if (-not (Test-Path -LiteralPath (Join-Path $Root "fonts\$src"))) { continue }
        $target = Join-Path $userFonts $YharnamFonts[$src][0]
        Copy-Item -LiteralPath (Join-Path $Root "fonts\$src") -Destination $target -Force
        Set-RegValue $fontKey $YharnamFonts[$src][1] $target ([Microsoft.Win32.RegistryValueKind]::String)
        [void][Yharnam.Native]::AddFontResource($target)
    }
    Send-Broadcast 0x1D $null   # WM_FONTCHANGE
    Write-Info ('Installed: ' + ((@($YharnamFonts.Keys) | Where-Object { Test-Path -LiteralPath (Join-Path $Root "fonts\$_") }) -join ', '))
}

# ------------------------------------------------------------------ assets
Write-Step 'Copying artwork'
Copy-Item -Path (Join-Path $Root 'assets\start*.png') -Destination $YharnamAssets -Force
Copy-Item -Path (Join-Path $Root 'assets\cursors\*') -Destination $YharnamCursors -Force
Write-Info "Start emblem and cursors -> $YharnamHome"

# ------------------------------------------------------------------ cursors
if (-not $SkipCursors) {
    Write-Step 'Applying the Yharnam cursor scheme'
    $paths = foreach ($role in $YharnamCursorMap.Keys) { '%LOCALAPPDATA%\Yharnam\cursors\' + $YharnamCursorMap[$role] }
    $expand = [Microsoft.Win32.RegistryValueKind]::ExpandString
    $i = 0
    foreach ($role in $YharnamCursorMap.Keys) {
        Set-RegValue 'Control Panel\Cursors' $role $paths[$i] $expand
        $i++
    }
    Set-RegValue 'Control Panel\Cursors' '' 'Yharnam' ([Microsoft.Win32.RegistryValueKind]::String)
    Set-RegValue 'Control Panel\Cursors' 'Scheme Source' 1 ([Microsoft.Win32.RegistryValueKind]::DWord)
    Set-RegValue 'Control Panel\Cursors\Schemes' 'Yharnam' ($paths -join ',') $expand
    Update-SystemCursors
    Write-Info "Saved as the 'Yharnam' scheme in Mouse settings > Additional mouse settings > Pointers"
}

# ------------------------------------------------------------------ colours
if (-not $SkipColors) {
    Write-Step 'Setting dark mode and blood-red accent colours'
    function Get-Rgb([string]$hex) {
        $h = $hex.TrimStart('#')
        return @([Convert]::ToByte($h.Substring(0, 2), 16), [Convert]::ToByte($h.Substring(2, 2), 16), [Convert]::ToByte($h.Substring(4, 2), 16))
    }
    function Get-ABGR([string]$hex) { $c = Get-Rgb $hex; ConvertTo-DWord ([int64]4278190080 + $c[2] * 65536 + $c[1] * 256 + $c[0]) }
    function Get-ARGB([string]$hex, [int]$alpha) { $c = Get-Rgb $hex; ConvertTo-DWord ([int64]$alpha * 16777216 + $c[0] * 65536 + $c[1] * 256 + $c[2]) }

    # Light3, Light2, Light1, Accent, Dark1, Dark2, Dark3, complement (brass)
    $palette = '#EE8F89', '#D9504F', '#B5302F', '#8E1C22', '#6E1419', '#520E12', '#36090C', '#A8875A'
    $bytes = New-Object byte[] 32
    for ($p = 0; $p -lt 8; $p++) { $c = Get-Rgb $palette[$p]; $bytes[$p * 4] = $c[0]; $bytes[$p * 4 + 1] = $c[1]; $bytes[$p * 4 + 2] = $c[2] }

    $dw = [Microsoft.Win32.RegistryValueKind]::DWord
    $accent = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'
    Set-RegValue $accent 'AccentPalette' $bytes ([Microsoft.Win32.RegistryValueKind]::Binary)
    Set-RegValue $accent 'AccentColorMenu' (Get-ABGR '#8E1C22') $dw
    Set-RegValue $accent 'StartColorMenu' (Get-ABGR '#520E12') $dw

    # Title bars and window borders: deep blood when focused, dark iron when not.
    $dwm = 'Software\Microsoft\Windows\DWM'
    Set-RegValue $dwm 'AccentColor' (Get-ABGR '#4E1015') $dw
    Set-RegValue $dwm 'AccentColorInactive' (Get-ABGR '#1A1414') $dw
    Set-RegValue $dwm 'ColorizationColor' (Get-ARGB '#4E1015' 0xC4) $dw
    Set-RegValue $dwm 'ColorizationAfterglow' (Get-ARGB '#4E1015' 0xC4) $dw
    Set-RegValue $dwm 'ColorPrevalence' 1 $dw

    $personalize = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    Set-RegValue $personalize 'AppsUseLightTheme' 0 $dw
    Set-RegValue $personalize 'SystemUsesLightTheme' 0 $dw
    Set-RegValue 'Control Panel\Desktop' 'AutoColorization' 0 $dw
    Send-SettingChange 'ImmersiveColorSet'
    Write-Info 'Dark mode on; accent is blood red; title bars and borders take the accent'
}

# ------------------------------------------------------------------ Rainmeter
if (-not $SkipRainmeter) {
    Write-Step 'Installing Rainmeter widgets'
    if (-not (Test-Path -LiteralPath $RainmeterExe)) {
        Write-Note 'Rainmeter is not installed; skipping widgets.'
    } else {
        $firstLaunch = -not (Test-Path -LiteralPath (Join-Path $RainmeterData 'Rainmeter.ini'))
        if ($firstLaunch) {
            # Let Rainmeter create its settings and skins folder before we add to them.
            Start-Process -FilePath $RainmeterExe
            for ($t = 0; $t -lt 30 -and -not (Test-Path -LiteralPath (Join-Path $RainmeterData 'Rainmeter.ini')); $t++) { Start-Sleep -Milliseconds 500 }
            Start-Sleep -Seconds 2
        }
        $skins = Get-RainmeterSkinsPath
        $src = Join-Path $Root 'rainmeter\Yharnam'
        $dest = Join-Path $skins 'Yharnam'
        $keep = '@Resources\Variables.inc', '@Resources\Whispers.txt'
        Get-ChildItem -LiteralPath $src -Recurse -File | ForEach-Object {
            $rel = $_.FullName.Substring($src.Length + 1)
            $target = Join-Path $dest $rel
            if (($keep -contains $rel) -and (Test-Path -LiteralPath $target)) { return }
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
            Copy-Item -LiteralPath $_.FullName -Destination $target -Force
        }
        $skinFonts = Join-Path $dest '@Resources\Fonts'
        New-Item -ItemType Directory -Force -Path $skinFonts | Out-Null
        foreach ($f in $YharnamFonts.Keys) { if (-not (Test-Path -LiteralPath (Join-Path $Root "fonts\$f"))) { continue }; Copy-Item -LiteralPath (Join-Path $Root "fonts\$f") -Destination (Join-Path $skinFonts $YharnamFonts[$f][0]) -Force }

        # Where YharnamHelper.ps1 writes; created up front so the widgets find it on first load.
        $dataDir = Join-Path $RainmeterData 'YharnamData'
        New-Item -ItemType Directory -Force -Path $dataDir | Out-Null
        $nowPlaying = Join-Path $dataDir 'nowplaying.txt'
        if (-not (Test-Path -LiteralPath $nowPlaying)) { [IO.File]::WriteAllText($nowPlaying, "None`n`n`n`n", $Utf8NoBom) }
        $echoes = Join-Path $dataDir 'echoes.txt'
        if (-not (Test-Path -LiteralPath $echoes)) { [IO.File]::WriteAllText($echoes, "0`n0`nidle", $Utf8NoBom) }

        $layoutDir = Join-Path $RainmeterData 'Layouts\Yharnam'
        New-Item -ItemType Directory -Force -Path $layoutDir | Out-Null
        Copy-Item -LiteralPath (Join-Path $Root 'rainmeter\Layouts\Yharnam\Rainmeter.ini') -Destination $layoutDir -Force

        if (-not (Get-Process -Name Rainmeter -ErrorAction SilentlyContinue)) {
            Start-Process -FilePath $RainmeterExe
            Start-Sleep -Seconds 4
        }
        & $RainmeterExe '!RefreshApp'
        Start-Sleep -Seconds 3
        & $RainmeterExe '!LoadLayout' 'Yharnam'
        Write-Info "Skins in $dest"
        Write-Info 'Loaded layout: Blood Pool, Hunter Status, Echoes, Hunter''s Dream, Hunter''s Clock, Whispers'
    }
}

# ------------------------------------------------------------------ Flow Launcher
if (-not $SkipFlowLauncher) {
    Write-Step 'Theming Flow Launcher'
    if (-not (Test-Path -LiteralPath $FlowExe)) {
        Write-Note 'Flow Launcher is not installed; skipping.'
    } else {
        $themes = Join-Path $FlowData 'Themes'
        New-Item -ItemType Directory -Force -Path $themes, (Split-Path -Parent $FlowSettings) | Out-Null
        Copy-Item -LiteralPath (Join-Path $Root 'flow-launcher\Yharnam.xaml') -Destination $themes -Force

        $running = Get-Process -Name 'Flow.Launcher' -ErrorAction SilentlyContinue
        if ($running) { $running | Stop-Process -Force; Start-Sleep -Seconds 2 }
        Backup-FileOnce $FlowSettings
        $s = if (Test-Path -LiteralPath $FlowSettings) { Get-Content -LiteralPath $FlowSettings -Raw | ConvertFrom-Json } else { [pscustomobject]@{} }
        Set-JsonProperty $s 'Theme' 'Yharnam'
        Set-JsonProperty $s 'QueryBoxFont' 'fleshandblood'
        Set-JsonProperty $s 'QueryBoxFontStyle' 'Normal'
        Set-JsonProperty $s 'QueryBoxFontWeight' 'Medium'
        Set-JsonProperty $s 'QueryBoxFontStretch' 'Normal'
        Set-JsonProperty $s 'QueryBoxFontSize' 20
        Set-JsonProperty $s 'ResultFont' 'fleshandblood'
        Set-JsonProperty $s 'ResultFontStyle' 'Normal'
        Set-JsonProperty $s 'ResultFontWeight' 'Medium'
        Set-JsonProperty $s 'ResultFontStretch' 'Normal'
        Set-JsonProperty $s 'ResultItemFontSize' 15
        Set-JsonProperty $s 'ResultSubFont' 'fleshandblood'
        Set-JsonProperty $s 'ResultSubFontStyle' 'Normal'
        Set-JsonProperty $s 'ResultSubFontWeight' 'Medium'
        Set-JsonProperty $s 'ResultSubFontStretch' 'Normal'
        Set-JsonProperty $s 'ResultSubItemFontSize' 12
        Set-JsonProperty $s 'ShowPlaceholder' $true
        Set-JsonProperty $s 'PlaceholderText' 'What is it you desire?'
        Write-JsonFile $FlowSettings $s
        Start-Process -FilePath $FlowExe
        Write-Info 'Theme "Yharnam" selected. Open it with Alt+Space.'
    }
}

# ------------------------------------------------------------------ Windows Terminal
if (-not $SkipTerminal) {
    Write-Step 'Theming Windows Terminal'
    $wt = Get-Content -LiteralPath (Join-Path $Root 'terminal\yharnam.json') -Raw | ConvertFrom-Json
    $found = @(Get-TerminalSettingsPaths)
    if ($found.Count -eq 0) { Write-Note 'No Windows Terminal settings file found (open Terminal once, then re-run).' }
    foreach ($path in $found) {
        Backup-FileOnce $path
        $j = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
        if (-not $j.PSObject.Properties['schemes']) { Set-JsonProperty $j 'schemes' @() }
        $j.schemes = @(@($j.schemes) | Where-Object { $_ -and $_.name -ne 'Yharnam' }) + $wt.scheme
        if (-not $j.PSObject.Properties['themes']) { Set-JsonProperty $j 'themes' @() }
        $j.themes = @(@($j.themes) | Where-Object { $_ -and $_.name -ne 'Yharnam' }) + $wt.theme
        Set-JsonProperty $j 'theme' 'Yharnam'
        if ($j.profiles -is [array]) { $j.profiles = [pscustomobject]@{ defaults = [pscustomobject]@{}; list = $j.profiles } }
        if (-not $j.profiles.PSObject.Properties['defaults']) { Set-JsonProperty $j.profiles 'defaults' ([pscustomobject]@{}) }
        foreach ($prop in $wt.profileDefaults.PSObject.Properties) { Set-JsonProperty $j.profiles.defaults $prop.Name $prop.Value }
        Write-JsonFile $path $j
        Write-Info "Updated $path"
    }
}

# ------------------------------------------------------------------ Windhawk styles
Write-Step 'Preparing Windhawk styles'
foreach ($name in 'taskbar-styler', 'start-menu-styler', 'notification-center-styler') {
    $text = [IO.File]::ReadAllText((Join-Path $Root "windhawk\$name.yaml"))
    $text = $text.Replace('%YHARNAM_ASSETS%', $YharnamAssets)
    [IO.File]::WriteAllText((Join-Path $YharnamWindhawk "$name.yaml"), $text, $Utf8NoBom)
}
Write-Info "Ready in $YharnamWindhawk"

# ------------------------------------------------------------------ Explorer
if (-not $NoExplorerRestart) {
    Write-Step 'Restarting Explorer so the taskbar picks up the new fonts and colours'
    Get-Process -Name explorer -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 3
    if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
}

# ------------------------------------------------------------------ what is left
$copy = Join-Path $Root 'tools\copy-windhawk.ps1'
Write-Host ''
Write-Host '== One manual step: the taskbar (Windhawk)' -ForegroundColor Red
Write-Host '   Windhawk compiles mods inside its own window, so these clicks are yours:' -ForegroundColor Gray
Write-Host '   1. Open Windhawk > Explore, install "Windows 11 Taskbar Styler".' -ForegroundColor Gray
Write-Host "   2. Run:  powershell -ExecutionPolicy Bypass -File `"$copy`" taskbar" -ForegroundColor Gray
Write-Host '      In the mod: Settings > switch to Textual mode > select all > paste > Save settings.' -ForegroundColor Gray
Write-Host '   3. Repeat with "Windows 11 Start Menu Styler" (start) and' -ForegroundColor Gray
Write-Host '      "Windows 11 Notification Center Styler" (notifications).' -ForegroundColor Gray
Write-Host ''
Write-Host '   The night is long. Good hunting.' -ForegroundColor DarkRed
