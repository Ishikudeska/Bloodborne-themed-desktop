#Requires -Version 5.1
<#
.SYNOPSIS
    Copies one of the prepared Windhawk style sheets to the clipboard.
.EXAMPLE
    .\copy-windhawk.ps1 taskbar        # Windows 11 Taskbar Styler
    .\copy-windhawk.ps1 start          # Windows 11 Start Menu Styler
    .\copy-windhawk.ps1 notifications  # Windows 11 Notification Center Styler
#>
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet('taskbar', 'start', 'notifications')]
    [string]$Mod
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Yharnam.Common.ps1')

$file = @{ taskbar = 'taskbar-styler'; start = 'start-menu-styler'; notifications = 'notification-center-styler' }[$Mod]
$modName = @{ taskbar = 'Windows 11 Taskbar Styler'; start = 'Windows 11 Start Menu Styler'; notifications = 'Windows 11 Notification Center Styler' }[$Mod]
$path = Join-Path $YharnamWindhawk "$file.yaml"
if (-not (Test-Path -LiteralPath $path)) { throw "Run install.ps1 first ($path not found)." }

Set-Clipboard -Value ([IO.File]::ReadAllText($path))
Write-Host "Copied the Yharnam style for '$modName'." -ForegroundColor Red
Write-Host 'In Windhawk: open the mod > Settings > Textual mode > select all > paste > Save settings.' -ForegroundColor Gray
