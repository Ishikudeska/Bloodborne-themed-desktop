#Requires -Version 5.1
<#
.SYNOPSIS
    Undoes install.ps1: restores your original colours, cursors, Terminal and Flow Launcher settings,
    and unloads the Yharnam widgets.

.PARAMETER Purge
    Also delete the Yharnam files: Rainmeter skins and layout, Flow Launcher theme, per-user fonts,
    and %LOCALAPPDATA%\Yharnam (including the backup, once it has been restored).

.NOTES
    Windhawk, Rainmeter and Flow Launcher themselves stay installed. Remove them with
    winget uninstall RamenSoftware.Windhawk / Rainmeter.Rainmeter / Flow-Launcher.Flow-Launcher
#>
[CmdletBinding()]
param([switch]$Purge)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'tools\Yharnam.Common.ps1')

# ------------------------------------------------------------------ registry
Write-Step 'Restoring colours and cursors'
$regBackup = Join-Path $YharnamBackup 'registry.json'
if (Test-Path -LiteralPath $regBackup) {
    Restore-RegSnapshot (Get-Content -LiteralPath $regBackup -Raw | ConvertFrom-Json)
    $schemes = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Control Panel\Cursors\Schemes', $true)
    if ($schemes) { $schemes.DeleteValue('Yharnam', $false); $schemes.Close() }
    Update-SystemCursors
    Send-SettingChange 'ImmersiveColorSet'
    Write-Info 'Original values restored'
} else {
    Write-Note "No backup found at $regBackup - colours and cursors left as they are."
}

# ------------------------------------------------------------------ files
Write-Step 'Restoring Windows Terminal and Flow Launcher settings'
$index = Join-Path $YharnamBackup 'files.json'
if (Test-Path -LiteralPath $index) {
    $flow = Get-Process -Name 'Flow.Launcher' -ErrorAction SilentlyContinue
    if ($flow) { $flow | Stop-Process -Force; Start-Sleep -Seconds 2 }
    foreach ($e in @(Get-Content -LiteralPath $index -Raw | ConvertFrom-Json)) {
        if ($e.Existed) {
            Copy-Item -LiteralPath (Join-Path $YharnamBackup $e.Copy) -Destination $e.Source -Force
            Write-Info "Restored $($e.Source)"
        } elseif (Test-Path -LiteralPath $e.Source) {
            Remove-Item -LiteralPath $e.Source -Force
            Write-Info "Removed $($e.Source) (it did not exist before)"
        }
    }
    if ($flow -and (Test-Path -LiteralPath $FlowExe)) { Start-Process -FilePath $FlowExe }
} else {
    Write-Info 'Nothing to restore'
}

# ------------------------------------------------------------------ Rainmeter
Write-Step 'Unloading the Rainmeter widgets'
if ((Test-Path -LiteralPath $RainmeterExe) -and (Get-Process -Name Rainmeter -ErrorAction SilentlyContinue)) {
    foreach ($config in $YharnamConfigs) { & $RainmeterExe '!DeactivateConfig' "Yharnam\$config" }
    Start-Sleep -Seconds 1
    Write-Info 'Widgets unloaded'
} else {
    Write-Info 'Rainmeter is not running'
}

# ------------------------------------------------------------------ purge
if ($Purge) {
    Write-Step 'Deleting Yharnam files'
    $skin = Join-Path (Get-RainmeterSkinsPath) 'Yharnam'
    $targets = @($skin, (Join-Path $RainmeterData 'Layouts\Yharnam'), (Join-Path $RainmeterData 'YharnamData'), (Join-Path $FlowData 'Themes\Yharnam.xaml'))
    foreach ($t in $targets) { if (Test-Path -LiteralPath $t) { Remove-Item -LiteralPath $t -Recurse -Force; Write-Info "Deleted $t" } }

    $userFonts = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    $fontKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows NT\CurrentVersion\Fonts', $true)
    foreach ($src in $YharnamFonts.Keys) {
        $file = Join-Path $userFonts $YharnamFonts[$src][0]
        if ($fontKey) { $fontKey.DeleteValue($YharnamFonts[$src][1], $false) }
        [void][Yharnam.Native]::RemoveFontResource($file)
        if (Test-Path -LiteralPath $file) {
            try { Remove-Item -LiteralPath $file -Force } catch { Write-Note "$file is in use; it will be removed after you sign out and delete it." }
        }
    }
    if ($fontKey) { $fontKey.Close() }
    Send-Broadcast 0x1D $null
    Write-Info 'Fonts removed'

    if (Test-Path -LiteralPath $YharnamHome) {
        try { Remove-Item -LiteralPath $YharnamHome -Recurse -Force; Write-Info "Deleted $YharnamHome" }
        catch { Write-Note "Could not delete everything in $YharnamHome (files in use). Delete it after signing out." }
    }
}

Write-Host ''
Write-Host '== Left for you' -ForegroundColor Red
Write-Host '   Windhawk: disable or uninstall the Taskbar, Start Menu and Notification Center Styler mods.' -ForegroundColor Gray
Write-Host '   Apps:     winget uninstall RamenSoftware.Windhawk / Rainmeter.Rainmeter / Flow-Launcher.Flow-Launcher' -ForegroundColor Gray
Write-Host '   Some colour changes finish applying after you sign out and back in.' -ForegroundColor Gray
