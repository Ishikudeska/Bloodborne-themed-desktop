# Yharnam: a Bloodborne-inspired Windows 11 rice

Dark iron, old brass, dried blood, and a moon that turns red when it's full. This covers the taskbar,
Start menu, notification center, desktop widgets, launcher, terminal, cursors, fonts and accent colors.
Your wallpapers stay as they are.

All artwork (the Start emblem, cursors and widget graphics) is drawn from code in this repo. No game assets are used.

## Install

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

The script:

| Step | What it does |
| --- | --- |
| Backup | Saves your current colors, cursors, Terminal and Flow Launcher settings to `%LOCALAPPDATA%\Yharnam\backup\original`. This only happens on the first run. |
| Apps | Uses winget to install **Windhawk**, **Rainmeter** and **Flow Launcher** if they're missing. Accept the UAC prompts. |
| Fonts | Installs Cinzel, Cinzel Decorative, Cormorant Garamond and Libre Baskerville for your user only. |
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

**Taskbar.** Near-black iron, with a brass hairline along the top edge that fades toward the screen edges.
The running-app indicator is blood red, wider for the active window. The clock uses Cinzel, the date
uses italic Baskerville, and the Start button becomes a crescent-moon-and-blood-drop emblem. Thumbnails,
tooltips, context menus, Alt+Tab, the volume popup and Task view all get the same dark panels with brass edges.

**Start menu and notification center.** The same panels and fonts, with blood-red hover and press states.
Jump lists, toasts and media controls are themed too.

**Widgets** (all can be dragged; right-click any of them to open settings):

| Widget | Shows |
| --- | --- |
| **Hunter Status** (top left) | A HUD-style readout. **Health** is free RAM, and an orange "rally" trail shows memory you just lost before it drains away. **Stamina** is CPU headroom. **Blood Vials** is free GB on C:. **Quicksilver** is GPU load. Hover over any item for an explanation. |
| **Paleblood Moon** (top right) | Tonight's real moon phase, drawn live, plus the days until it's full. At the full moon it turns into the **Blood Moon**. |
| **Hunter's Dream** (right) | A launcher styled like an in-game menu: Byrgenwerth (Zen), Workshop (VS Code), Lantern (Terminal), Archives (Files), The Hunt (Steam), Choir (Spotify), Messengers (Discord). |
| **Echoes** (bottom right) | **Blood Echoes** is the kilobytes you've downloaded; middle-click to drop them (reset). **Insight** is hours of uptime. |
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
| Launcher apps, 12/24-hour clock, hemisphere, quote interval, vial drive | `Documents\Rainmeter\Skins\Yharnam\@Resources\Variables.inc`. Then right-click a widget and choose **Refresh skin**. |
| Quotes | `...\@Resources\Whispers.txt`, one per line |
| Widget positions | Drag them, or edit `rainmeter\Layouts\Yharnam\Rainmeter.ini` (set for a 1920×1080 primary monitor) |
| Taskbar colors | The `styleConstants` at the bottom of the taskbar style in Windhawk (`Blood`, `Brass`, `Bone`, `Iron`...) |
| Windows Start logo back | Delete the two `StartButton` entries from the taskbar style |
| Cursors / emblem artwork | Edit `tools\build-assets.ps1`, run it, then re-run `install.ps1 -SkipApps` |

Reinstalling keeps your edited `Variables.inc` and `Whispers.txt`.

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

- Fonts: [Cinzel](https://fonts.google.com/specimen/Cinzel), [Cormorant Garamond](https://fonts.google.com/specimen/Cormorant+Garamond),
  [Libre Baskerville](https://fonts.google.com/specimen/Libre+Baskerville), all under the SIL Open Font License (see `fonts\licenses`).
- Taskbar, Start and notification styling run on the [Windhawk](https://windhawk.net) styler mods.
- Quotes in `Whispers.txt` are short lines from *Bloodborne* (FromSoftware / Sony Interactive Entertainment).
  This is an unofficial fan theme for personal use.
