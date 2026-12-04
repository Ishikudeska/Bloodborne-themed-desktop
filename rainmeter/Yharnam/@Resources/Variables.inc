[Variables]
; =====================================================================
;  YHARNAM - settings shared by every widget in this suite.
;  Edit, save, then right-click any widget > Refresh skin
;  (or Refresh all from the Rainmeter tray icon).
; =====================================================================

; ---- Palette (R,G,B) -------------------------------------------------
Abyss=11,9,9
Bone=217,205,180
Faded=140,128,112
Brass=168,135,90
BrassLight=201,166,107
Blood=192,38,45
BloodLight=224,62,66
BloodDeep=106,18,22
Rally=200,122,52
Stamina=104,136,74
StaminaDeep=48,70,36
Quicksilver=170,190,210
Moon=236,230,214
BloodMoon=200,64,54

; ---- Fonts (shipped in @Resources\Fonts and loaded automatically) ----
; "flesh and blood" by JoannaVu (free for personal use; get it from
; https://www.fontspace.com/flesh-and-blood-font-f42504). It has one weight,
; Medium (500); a heavier FontWeight would be faked by Windows. It has no
; colon, apostrophe, hyphen or symbols, so Windows draws those from another font.
FontDisplay=fleshandblood
FontBody=fleshandblood
FontText=fleshandblood
FontWeight=500

; ---- Hunter's Clock --------------------------------------------------
; 1 = 24-hour clock, 0 = 12-hour clock
Use24Hour=0

; ---- Echoes ----------------------------------------------------------
; Blood Echoes count your time at the desk. This many minutes without
; keyboard or mouse input pauses the count. Sleep or restart loses them.
IdleMinutes=5

; ---- Blood Pool (behind the taskbar) ---------------------------------
; Milliseconds between frames: 40 = 25 fps. Raise it (e.g. 60) to use less CPU,
; lower it (33 = 30 fps) for smoother waves.
PoolUpdateMs=40
; How far waves may crest above the taskbar, in pixels.
PoolHeadroom=18
; Resting level of the surface, in pixels below the taskbar's top edge.
PoolLevel=3
; Wave strength: 1 = normal, 0.5 = calm, 2 = stormy.
PoolStrength=1

; ---- Paleblood Moon (optional skin, not in the default layout) -------
; North or South: which side of the moon is lit while it waxes
Hemisphere=North

; ---- Whispers --------------------------------------------------------
; Minutes between quotes. Click a quote to skip ahead.
; The quotes live in @Resources\Whispers.txt - add your own.
WhisperMinutes=15

; ---- Hunter Status ---------------------------------------------------
; Drive whose free space (GB) is shown as your Blood Vials
VialDrive=C:
; Bar sizes in pixels (the fill, not counting the frame).
HealthWidth=340
HealthHeight=8
StaminaWidth=270
StaminaHeight=5
; Frame thickness around each fill. Match these to your frame image if you use
; one (health-back.png / stamina-back.png), so the fill sits inside its opening.
HealthPadX=2
HealthPadY=2
StaminaPadX=2
StaminaPadY=2
; The lights at the end of each bar. 1 = hide them.
HideTipGlow=0
; The item box beside the vials shows what is playing (Spotify, browsers...).
; 1 = hide it and stop its small background helper.
HideNowPlaying=0

; ---- Hunter's Dream launcher -----------------------------------------
; Name = large label, Note = small caption, Path = program, file, folder
; or URL to open. Paths are run through Windows, so anything you could
; type into Win+R works here.
App1Name=Byrgenwerth
App1Note=Browser
App1Path=zen.exe

App2Name=Workshop
App2Note=Code
App2Path=code.exe

App3Name=Lantern
App3Note=Terminal
App3Path=wt.exe

App4Name=Archives
App4Note=Files
App4Path=explorer.exe

App5Name=The Hunt
App5Note=Steam
App5Path=steam://open/main

App6Name=Choir
App6Note=Music
App6Path=spotify:

App7Name=Messengers
App7Note=Discord
App7Path=discord://-/channels/@me
