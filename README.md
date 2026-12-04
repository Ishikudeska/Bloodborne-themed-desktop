# Yharnam: a Bloodborne-inspired Windows 11 rice

Dark iron, old brass, dried blood, and blood echoes earned by the hour. This covers the taskbar,
Start menu, notification center, desktop widgets, launcher, terminal, cursors, fonts and accent colors.
Your wallpapers stay as they are.

All artwork (the Start emblem, cursors and widget graphics) is drawn from code in this repo. No game assets are
included, but you can drop in your own icons (see Customize).

## Install

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

The script:

| Step | What it does |
| --- | --- |
| Backup | Saves your current colors, cursors, Terminal and Flow Launcher settings to `%LOCALAPPDATA%\Yharnam\backup\original`. This only happens on the first run. |
| Apps | Uses winget to install **Windhawk**, **Rainmeter** and **Flow Launcher** if they're missing. Accept the UAC prompts. |
| Fonts | Installs the fonts in `fonts\` for your user only. The rice uses **flesh and blood** by JoannaVu, which is free for personal use and so isn't included. Download it from [FontSpace](https://www.fontspace.com/flesh-and-blood-font-f42504) into `fonts\` before installing. |
| Cursors | Applies the Yharnam cursor scheme: 17 cursors, including animated busy cursors. |
| Colors | Turns on dark mode and sets a blood-red accent. Focused title bars and borders turn deep red; unfocused ones turn dark iron. |
| Widgets | Copies the Rainmeter suite to `Documents\Rainmeter\Skins\Yharnam` and loads the layout. |
| Launcher | Adds the Yharnam theme, fonts and placeholder text to Flow Launcher (opens with Alt+Space). |
| Terminal | Adds the Yharnam color scheme and tab theme, then sets them as the defaults for all profiles. |
| Explorer | Restarts Explorer so the taskbar picks up the new fonts. Any open File Explorer windows will close. |

Use switches to skip parts: `-SkipApps -SkipFonts -SkipCursors -SkipColors -SkipRainmeter -SkipFlowLauncher -SkipTerminal -NoExplorerRestart`.

### One manual step: Windhawk

Windhawk compiles each mod inside its own window, so a script can't install mods for you. You'll do this three times:

1. Open **Windhawk**, go to **Explore**, then search for and install the mod.
2. Copy its style sheet: `.\tools\copy-windhawk.ps1 taskbar`
3. In the mod, open **Settings**, switch to **Textual mode**, select all, paste, then click **Save settings**.

| Mod | Copy command |
| --- | --- |
| Windows 11 Taskbar Styler | `.\tools\copy-windhawk.ps1 taskbar` |
| Windows 11 Start Menu Styler | `.\tools\copy-windhawk.ps1 start` |
| Windows 11 Notification Center Styler | `.\tools\copy-windhawk.ps1 notifications` |

`install.ps1` fills in the path to the Start emblem image, so copy from the generated files (that's what the
command does) rather than from `windhawk\` in this repo.

## What you get

**Taskbar.** Transparent, floating over the Blood Pool widget. To go back to solid dark iron without the pool, swap the `Iron` style constant for the gradient noted next to it.
The running-app indicator is blood red, wider for the active window. All text uses the gothic *flesh and blood* typeface,
and the Start button becomes a crescent-moon-and-blood-drop emblem. Thumbnails,
tooltips, context menus, Alt+Tab, the volume popup and Task view all get the same dark panels with brass edges.

**Start menu and notification center.** The same panels and fonts, with blood-red hover and press states.
Jump lists, toasts and media controls are themed too.

**Widgets** (all can be dragged; right-click any of them to open settings):

| Widget | Shows |
| --- | --- |
| **Hunter Status** (top left) | A HUD-style readout. **Health** is free RAM, and an orange "rally" trail shows memory you just lost before it drains away. **Stamina** is CPU headroom. Each bar has a light at the end of the fill and a small light marking its maximum. **Blood Vials** (free GB on C:) and **Quicksilver** (GPU load) sit in tiles like the game's quick items. Beside them, the **item box** shows the cover and title of whatever is playing (Spotify, browsers, anything in the Windows volume flyout). Click it to play or pause, and scroll for next or previous. Hover over any item for an explanation. |
| **Hunter's Dream** (right) | A launcher styled like an in-game menu: Byrgenwerth (Zen), Workshop (VS Code), Lantern (Terminal), Archives (Files), The Hunt (Steam), Choir (Spotify), Messengers (Discord). |
| **Blood Pool** (behind the taskbar, all monitors) | A pool of blood whose surface moves with whatever is playing. Its 24 audio bands drive six wave layers, from long sub-bass swells to fast high-frequency ripples, with pointed crests on the short waves. Loud music adds cross-moving chop, kick drums drop wide splashes, and snares drop small ones. Waves can crest a little above the taskbar. With no sound it settles into a slow swell. Needs the Yharnam taskbar style, which makes the taskbar transparent. Settings are `PoolUpdateMs` (frame rate and CPU), `PoolStrength`, `PoolHeadroom` and `PoolLevel`. It adds well under 1% of total CPU on a modern PC. |
| **Echoes** (top right) | **Blood Echoes** is your time at the desk: one echo per second while you're using the PC. 5 minutes without keyboard or mouse input pauses the count; sleep, restart or shutdown is death, and the echoes are lost. Middle-click to drop them yourself. **Insight** is hours since Windows started. |
| **Hunter's Clock** (bottom left) | The time, a date line like *"Thursday, the Third of December"*, and the phase of the hunt: Daybreak, Evening, Night, then Blood Moon after 10 pm. |
| **Whispers** (under the clock) | A quote from the game every 15 minutes. Click it for another. |

**Cursors**

![Cursor set](assets/preview-cursors.png)

**Flow Launcher.** Dark iron and brass, with blood-red matches and selection. The search box asks
*"What is it you desire?"*

**Windows Terminal.** A warm, low-contrast scheme with blood reds, brass yellows and muted blues.

## Customize

| To change | Edit |
| --- | --- |
| Launcher apps, 12/24-hour clock, idle time before echoes pause (`IdleMinutes`), quote interval, vial drive | `Documents\Rainmeter\Skins\Yharnam\@Resources\Variables.inc`. Then right-click a widget and choose **Refresh skin**. |
| Quotes | `...\@Resources\Whispers.txt`, one per line |
| HUD icons and bar textures | Put your own PNGs in `...\@Resources\Images` (right-click Hunter Status, then **Open the custom images folder**). Icons: `vial.png`, `bullet.png`, `insight.png`, `echoes.png`. Bars: `health.png`, `rally.png`, `health-back.png`, `stamina.png`, `stamina-back.png`. Item box background: `item-back.png`. Then refresh the widget. Delete a file to go back to the drawn version. In `Variables.inc`, `HealthWidth/HealthHeight/StaminaWidth/StaminaHeight` set the fill sizes, `HealthPadX/Y` and `StaminaPadX/Y` set the frame thickness so a frame image's opening lines up with the fill, and `HideTipGlow=1` turns off the light at the end of each bar. These images are gitignored; keep them out of anything you share. |
| Widget positions | Drag them, or edit `rainmeter\Layouts\Yharnam\Rainmeter.ini` (set for a 1920×1080 primary monitor) |
| Taskbar colors | The `styleConstants` at the bottom of the taskbar style in Windhawk (`Blood`, `Brass`, `Bone`, `Iron`...) |
| Windows Start logo back | Delete the two `StartButton` entries from the taskbar style |
| Cursors / emblem artwork | Edit `tools\build-assets.ps1`, run it, then re-run `install.ps1 -SkipApps` |

Reinstalling keeps your edited `Variables.inc` and `Whispers.txt`.

**Fonts.** Everything uses *flesh and blood* (one weight, Medium). It has letters, digits, comma and period only. Windows draws any other character (colons, apostrophes, hyphens, symbols) from a fallback font, and the clock draws its colon in Georgia. To use a different font, change `FontDisplay/FontBody/FontText` and `FontWeight` in `Variables.inc`, the `FontFamily` lines in the Windhawk styles, and the fonts in Flow Launcher's settings. Windows Terminal keeps a monospace font, because a proportional font breaks its column alignment.

The item box and the blood echoes get their data from a small hidden PowerShell helper (`@Resources\Scripts\YharnamHelper.ps1`, about 100 MB of memory).
One copy runs while the Hunter Status or Echoes widget is loaded. It exits when Rainmeter closes and only writes to `%APPDATA%\Rainmeter\YharnamData`.
Set `HideNowPlaying=1` in `Variables.inc` to hide the box. The helper keeps running for the echoes while the Echoes widget is loaded.

The **Paleblood Moon** widget (the real moon phase, which turns to blood when full) is no longer in the default layout but still installed. Load it from the Rainmeter tray icon under Skins > Yharnam > Moon.

**Palette**

| Name | Hex | Used for |
| --- | --- | --- |
| Abyss | `#0B0909` | backgrounds |
| Bone | `#D9CDB4` | main text |
| Faded | `#8C8070` | secondary text |
| Brass | `#A8875A` | borders, accents |
| Blood | `#C0262D` | indicators, highlights |
| Blood (deep) | `#4E1015` | title bars |

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1          # restore settings, unload widgets
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -Purge   # also delete skins, fonts and theme files
```

Then disable the three styler mods in Windhawk. The apps stay installed until you run
`winget uninstall RamenSoftware.Windhawk` (and `Rainmeter.Rainmeter`, `Flow-Launcher.Flow-Launcher`).

## Troubleshooting

- **Taskbar styles do nothing.** Restart Explorer from Task Manager. Windhawk styles depend on Windows'
  internal element names, which can change on Insider builds. If one part stops working, that target needs updating.
- **The taskbar clock uses the wrong font.** Sign out and back in. Explorer can hold on to its font list.
- **The title bar color doesn't change right away.** Sign out and back in. Some accent changes only apply then.
- **A widget shows a blank value.** Right-click it and choose **Refresh skin**. GPU load (Quicksilver)
  needs the Windows GPU performance counters, which are available on Windows 10 1709 and later.

## Credits

- Font: [flesh and blood](https://www.fontspace.com/flesh-and-blood-font-f42504) by JoannaVu, free for personal use. Commercial licensing goes through the designer. It is not redistributed here.
- Taskbar, Start and notification styling run on the [Windhawk](https://windhawk.net) styler mods.
- Quotes in `Whispers.txt` are short lines from *Bloodborne* (FromSoftware / Sony Interactive Entertainment).
  This is an unofficial fan theme for personal use.
