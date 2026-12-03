#Requires -Version 5.1
<#
.SYNOPSIS
  Renders the Yharnam assets: the Start button emblem (PNG) and the cursor set (.cur / .ani).

.DESCRIPTION
  Everything is drawn from code with System.Drawing, so there are no third-party images involved.
  All shapes are designed on a 32 x 32 grid and rendered at several sizes, so cursors stay crisp
  when the Windows cursor size is increased.

  Output (default): ..\assets\start*.png, ..\assets\cursors\*.cur|*.ani, ..\assets\preview-cursors.png
#>
param(
    [string]$OutDir = (Join-Path $PSScriptRoot '..\assets'),
    [string]$FontDir = (Join-Path $PSScriptRoot '..\fonts')
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$OutDir = [IO.Path]::GetFullPath($OutDir)
$CurDir = Join-Path $OutDir 'cursors'
New-Item -ItemType Directory -Force -Path $OutDir, $CurDir | Out-Null

# ------------------------------------------------------------------ palette
function C([string]$hex, [int]$a = 255) {
    $h = $hex.TrimStart('#')
    [Drawing.Color]::FromArgb($a,
        [Convert]::ToInt32($h.Substring(0, 2), 16),
        [Convert]::ToInt32($h.Substring(2, 2), 16),
        [Convert]::ToInt32($h.Substring(4, 2), 16))
}
$Ink        = C '0A0707'
$IronTop    = C '342829'
$IronBot    = C '0E0A0A'
$Brass      = C 'C9A66B'
$BrassLight = C 'E6C88C'
$Bone       = C 'E6DAC0'
$BoneDeep   = C 'B9AA8C'
$Faded      = C '8C8070'
$Blood      = C 'C8262E'
$BloodTop   = C 'D8353B'
$BloodBot   = C '5E1013'

# ------------------------------------------------------------------ drawing helpers
function New-Canvas([int]$size, [double]$grid = 32) {
    $bmp = New-Object Drawing.Bitmap $size, $size, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.CompositingQuality = [Drawing.Drawing2D.CompositingQuality]::HighQuality
    $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.Clear([Drawing.Color]::Transparent)
    $g.ScaleTransform([single]($size / $grid), [single]($size / $grid))
    return @{ Bmp = $bmp; G = $g }
}

function Pt([double]$x, [double]$y) { New-Object Drawing.PointF ([single]$x), ([single]$y) }

function New-PolyPath([double[]]$xy) {
    $pts = New-Object 'System.Collections.Generic.List[System.Drawing.PointF]'
    for ($i = 0; $i -lt $xy.Length; $i += 2) { $pts.Add((Pt $xy[$i] $xy[$i + 1])) }
    $p = New-Object Drawing.Drawing2D.GraphicsPath
    $p.AddPolygon($pts.ToArray())
    return $p
}

function New-RoundPen([Drawing.Color]$color, [double]$width) {
    $pen = New-Object Drawing.Pen $color, ([single]$width)
    $pen.LineJoin = [Drawing.Drawing2D.LineJoin]::Round
    $pen.StartCap = [Drawing.Drawing2D.LineCap]::Round
    $pen.EndCap = [Drawing.Drawing2D.LineCap]::Round
    return $pen
}

function New-VGradient($path, [Drawing.Color]$top, [Drawing.Color]$bottom) {
    $b = $path.GetBounds()
    $rect = New-Object Drawing.RectangleF ($b.X - 0.5), ($b.Y - 0.5), ($b.Width + 1), ($b.Height + 1)
    return New-Object Drawing.Drawing2D.LinearGradientBrush $rect, $top, $bottom, ([single]90)
}

# A filled plate: dark outer outline (keeps it visible on light backgrounds), gradient fill, metal edge.
function Draw-Plate($g, $path, [Drawing.Color]$top, [Drawing.Color]$bottom, [Drawing.Color]$edge,
                    [double]$outline = 3.0, [double]$edgeWidth = 1.15) {
    $pen = New-RoundPen $Ink $outline; $g.DrawPath($pen, $path); $pen.Dispose()
    $br = New-VGradient $path $top $bottom; $g.FillPath($br, $path); $br.Dispose()
    $pen = New-RoundPen $edge $edgeWidth; $g.DrawPath($pen, $path); $pen.Dispose()
}

function Draw-Line2($g, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [Drawing.Color]$color,
                    [double]$width = 1.25, [double]$outline = 3.0) {
    $pen = New-RoundPen $Ink $outline; $g.DrawLine($pen, (Pt $x1 $y1), (Pt $x2 $y2)); $pen.Dispose()
    $pen = New-RoundPen $color $width; $g.DrawLine($pen, (Pt $x1 $y1), (Pt $x2 $y2)); $pen.Dispose()
}

function Fill-Circle($g, [Drawing.Color]$color, [double]$cx, [double]$cy, [double]$r) {
    $br = New-Object Drawing.SolidBrush $color
    $g.FillEllipse($br, [single]($cx - $r), [single]($cy - $r), [single](2 * $r), [single](2 * $r))
    $br.Dispose()
}

function Draw-Circle($g, [Drawing.Color]$color, [double]$cx, [double]$cy, [double]$r, [double]$width) {
    $pen = New-RoundPen $color $width
    $g.DrawEllipse($pen, [single]($cx - $r), [single]($cy - $r), [single](2 * $r), [single](2 * $r))
    $pen.Dispose()
}

# Teardrop with its round end centred on (cx, cy) and its point straight up.
function New-DropPath([double]$cx, [double]$cy, [double]$r, [double]$stretch = 2.3) {
    $theta = [math]::Acos(1.0 / $stretch) * 180 / [math]::PI
    $a1 = -90 + $theta
    $p = New-Object Drawing.Drawing2D.GraphicsPath
    $p.AddLine((Pt $cx ($cy - $stretch * $r)), (Pt ($cx + $r * [math]::Cos($a1 * [math]::PI / 180)) ($cy + $r * [math]::Sin($a1 * [math]::PI / 180))))
    $p.AddArc([single]($cx - $r), [single]($cy - $r), [single](2 * $r), [single](2 * $r), [single]$a1, [single](360 - 2 * $theta))
    $p.CloseFigure()
    return $p
}

# ------------------------------------------------------------------ cursor shapes (32-unit grid)
$ArrowUnit = @(0, 0, 0, 16.5, 4, 12.8, 6.9, 19.4, 9.3, 18.4, 6.5, 11.9, 11.7, 11.9)

function Draw-Arrow($g, [string]$variant = 'iron', [double]$s = 1.4, [double]$ox = 2.5, [double]$oy = 2) {
    $xy = New-Object double[] $ArrowUnit.Count
    for ($i = 0; $i -lt $ArrowUnit.Count; $i += 2) {
        $xy[$i] = $ArrowUnit[$i] * $s + $ox
        $xy[$i + 1] = $ArrowUnit[$i + 1] * $s + $oy
    }
    $path = New-PolyPath $xy
    if ($variant -eq 'blood') {
        Draw-Plate $g $path $BloodTop $BloodBot $Bone
        $stripe = C 'E6DAC0' 200
    } else {
        Draw-Plate $g $path $IronTop $IronBot $Brass
        $stripe = C 'C8262E' 235
    }
    # A thin inner edge down the left side, like the honed edge of a blade.
    $pen = New-RoundPen $stripe (0.62 * $s)
    $g.DrawLine($pen, (Pt ($ox + 0.95 * $s) ($oy + 3.4 * $s)), (Pt ($ox + 0.95 * $s) ($oy + 13.9 * $s)))
    $pen.Dispose()
    $path.Dispose()
}

function Draw-Spinner($g, [double]$cx, [double]$cy, [double]$r, [int]$frame, [int]$frames,
                      [double]$head = 2.3, [double]$ringWidth = 1.1) {
    Draw-Circle $g $Ink $cx $cy $r ($ringWidth + 2.0)
    Draw-Circle $g (C 'A8875A' 210) $cx $cy $r $ringWidth
    $trail = 7
    $start = -90 + $frame * 360.0 / $frames
    $dots = @()
    for ($i = 0; $i -lt $trail; $i++) {
        $ang = ($start - $i * 20) * [math]::PI / 180
        $t = $i / ($trail - 1)
        $dots += , @(($cx + $r * [math]::Cos($ang)), ($cy + $r * [math]::Sin($ang)), ($head * (1 - 0.6 * $t)), $t)
    }
    foreach ($d in $dots) { Fill-Circle $g $Ink $d[0] $d[1] ($d[2] + 0.85) }
    for ($i = $dots.Count - 1; $i -ge 0; $i--) {
        $d = $dots[$i]; $t = $d[3]
        $col = [Drawing.Color]::FromArgb([int](255 - 150 * $t), [int](216 - 110 * $t), [int](53 - 37 * $t), [int](59 - 40 * $t))
        Fill-Circle $g $col $d[0] $d[1] $d[2]
    }
}

$QuestionPath = $null
function Get-QuestionPath {
    if ($script:QuestionPath) { return $script:QuestionPath }
    $p = New-Object Drawing.Drawing2D.GraphicsPath
    $family = $null
    $fontFile = Join-Path $FontDir 'LibreBaskerville[wght].ttf'
    if (Test-Path -LiteralPath $fontFile) {
        $pfc = New-Object Drawing.Text.PrivateFontCollection
        $pfc.AddFontFile($fontFile)
        $family = $pfc.Families[0]
    } else {
        $family = New-Object Drawing.FontFamily 'Georgia'
    }
    $p.AddString('?', $family, 0, [single]20, (Pt 0 0), [Drawing.StringFormat]::GenericTypographic)
    $b = $p.GetBounds()
    $scale = [math]::Min(11 / $b.Width, 16.5 / $b.Height)
    $m = New-Object Drawing.Drawing2D.Matrix
    $m.Translate([single]18.8, [single]13.4)
    $m.Scale([single]$scale, [single]$scale)
    $m.Translate([single](-$b.X), [single](-$b.Y))
    $p.Transform($m)
    $script:QuestionPath = $p
    return $p
}

function Draw-DoubleArrow($g, [double]$angle) {
    $path = New-PolyPath @(16, 2.5, 22.5, 9.5, 18.3, 9.5, 18.3, 22.5, 22.5, 22.5, 16, 29.5, 9.5, 22.5, 13.7, 22.5, 13.7, 9.5, 9.5, 9.5)
    if ($angle -ne 0) {
        $m = New-Object Drawing.Drawing2D.Matrix
        $m.RotateAt([single]$angle, (Pt 16 16))
        $path.Transform($m)
    }
    Draw-Plate $g $path $IronTop $IronBot $Brass
    $path.Dispose()
}

# name -> @{ Draw = { param($g, $frame) ... }; Hot = @(x, y); Frames = n }
$Cursors = [ordered]@{
    'arrow' = @{ Hot = @(2.3, 1.8); Draw = { param($g, $f) Draw-Arrow $g 'iron' } }
    'link'  = @{ Hot = @(2.3, 1.8); Draw = { param($g, $f) Draw-Arrow $g 'blood' } }
    'help'  = @{ Hot = @(2.0, 1.5); Draw = {
            param($g, $f)
            Draw-Arrow $g 'iron' 1.25 2 1.5
            $q = Get-QuestionPath
            $pen = New-RoundPen $Ink 2.8; $g.DrawPath($pen, $q); $pen.Dispose()
            $br = New-VGradient $q $Bone $BoneDeep; $g.FillPath($br, $q); $br.Dispose()
        } }
    'busy' = @{ Hot = @(16, 16); Frames = 12; Draw = {
            param($g, $f)
            Draw-Spinner $g 16 16 10.5 $f 12
            $diamond = New-PolyPath @(16, 13.4, 18.6, 16, 16, 18.6, 13.4, 16)
            Draw-Plate $g $diamond $BrassLight (C '8A6A3A') $Brass 2.4 0.6
        } }
    'working' = @{ Hot = @(2.0, 1.5); Frames = 12; Draw = {
            param($g, $f)
            Draw-Arrow $g 'iron' 1.25 2 1.5
            Draw-Spinner $g 23.6 23.6 5.4 $f 12 1.55 0.9
        } }
    'precision' = @{ Hot = @(16, 16); Draw = {
            param($g, $f)
            Draw-Circle $g $Ink 16 16 7 2.8
            Draw-Circle $g (C 'A8875A' 230) 16 16 7 0.9
            Draw-Line2 $g 16 2.5 16 12.2 $Bone 1.2
            Draw-Line2 $g 16 19.8 16 29.5 $Bone 1.2
            Draw-Line2 $g 2.5 16 12.2 16 $Bone 1.2
            Draw-Line2 $g 19.8 16 29.5 16 $Bone 1.2
            Fill-Circle $g $Ink 16 16 2.3
            Fill-Circle $g $Blood 16 16 1.4
        } }
    'text' = @{ Hot = @(16, 16); Draw = {
            param($g, $f)
            $p = New-Object Drawing.Drawing2D.GraphicsPath
            $p.StartFigure(); $p.AddBezier((Pt 12.2 5.0), (Pt 14.3 5.0), (Pt 16 5.5), (Pt 16 7.4)); $p.AddLine((Pt 16 7.4), (Pt 16 24.6)); $p.AddBezier((Pt 16 24.6), (Pt 16 26.5), (Pt 14.3 27.0), (Pt 12.2 27.0))
            $p.StartFigure(); $p.AddBezier((Pt 19.8 5.0), (Pt 17.7 5.0), (Pt 16 5.5), (Pt 16 7.4))
            $p.StartFigure(); $p.AddBezier((Pt 16 24.6), (Pt 16 26.5), (Pt 17.7 27.0), (Pt 19.8 27.0))
            $pen = New-RoundPen $Ink 3.4; $g.DrawPath($pen, $p); $pen.Dispose()
            $pen = New-RoundPen $Bone 1.35; $g.DrawPath($pen, $p); $pen.Dispose()
            Fill-Circle $g $Blood 16 16 0.75
            $p.Dispose()
        } }
    'handwriting' = @{ Hot = @(2.6, 29.4); Draw = {
            param($g, $f)
            $vane = New-Object Drawing.Drawing2D.GraphicsPath
            $vane.AddBezier((Pt 9.5 21.5), (Pt 10.6 9.6), (Pt 19.9 3.6), (Pt 28.6 2.6))
            $vane.AddBezier((Pt 28.6 2.6), (Pt 26.6 10.6), (Pt 19.6 18.6), (Pt 9.5 21.5))
            $vane.CloseFigure()
            $pen = New-RoundPen $Ink 2.6; $g.DrawPath($pen, $vane); $g.DrawLine($pen, (Pt 6.0 26.0), (Pt 27.0 4.4)); $pen.Dispose()
            $br = New-VGradient $vane $Bone $BoneDeep; $g.FillPath($br, $vane); $br.Dispose()
            $pen = New-RoundPen (C '8C8070' 200) 0.55
            foreach ($t in 0.3, 0.48, 0.66) {
                $sx = 9.5 + 18.5 * $t; $sy = 21.5 - 18.5 * $t
                $g.DrawLine($pen, (Pt $sx $sy), (Pt ($sx - 4.2 + 2 * $t) ($sy - 2.2 - 2 * $t)))
            }
            $pen.Dispose()
            $pen = New-RoundPen $Brass 0.95; $g.DrawLine($pen, (Pt 7.2 24.8), (Pt 27.0 4.4)); $pen.Dispose()
            $nib = New-PolyPath @(2.4, 29.6, 5.3, 23.9, 8.1, 26.7)
            Draw-Plate $g $nib $IronTop $IronBot $Brass 2.4 0.8
            Fill-Circle $g $Blood 2.9 29.1 0.95
            $vane.Dispose(); $nib.Dispose()
        } }
    'unavailable' = @{ Hot = @(16, 16); Draw = {
            param($g, $f)
            Fill-Circle $g (C '0A0707' 110) 16 16 10
            Draw-Circle $g $Ink 16 16 10 5.4
            $pen = New-RoundPen $Ink 5.4; $g.DrawLine($pen, (Pt 9 9), (Pt 23 23)); $pen.Dispose()
            Draw-Circle $g $Blood 16 16 10 2.8
            $pen = New-RoundPen $Blood 2.8; $g.DrawLine($pen, (Pt 9 9), (Pt 23 23)); $pen.Dispose()
        } }
    'vert'  = @{ Hot = @(16, 16); Draw = { param($g, $f) Draw-DoubleArrow $g 0 } }
    'horz'  = @{ Hot = @(16, 16); Draw = { param($g, $f) Draw-DoubleArrow $g 90 } }
    'dgn1'  = @{ Hot = @(16, 16); Draw = { param($g, $f) Draw-DoubleArrow $g -45 } }
    'dgn2'  = @{ Hot = @(16, 16); Draw = { param($g, $f) Draw-DoubleArrow $g 45 } }
    'move'  = @{ Hot = @(16, 16); Draw = {
            param($g, $f)
            $p = New-PolyPath @(16, 2.5, 21.6, 8.6, 17.9, 8.6, 17.9, 14.1, 23.4, 14.1, 23.4, 10.4, 29.5, 16, 23.4, 21.6, 23.4, 17.9, 17.9, 17.9, 17.9, 23.4, 21.6, 23.4, 16, 29.5, 10.4, 23.4, 14.1, 23.4, 14.1, 17.9, 8.6, 17.9, 8.6, 21.6, 2.5, 16, 8.6, 10.4, 8.6, 14.1, 14.1, 14.1, 14.1, 8.6, 10.4, 8.6)
            Draw-Plate $g $p $IronTop $IronBot $Brass
            Fill-Circle $g $Blood 16 16 1.1
            $p.Dispose()
        } }
    'alternate' = @{ Hot = @(16, 2.5); Draw = {
            param($g, $f)
            $p = New-PolyPath @(16, 2.5, 23, 10.5, 18.3, 10.5, 18.3, 29, 13.7, 29, 13.7, 10.5, 9, 10.5)
            Draw-Plate $g $p $IronTop $IronBot $Brass
            $p.Dispose()
        } }
    'pin' = @{ Hot = @(2.0, 1.5); Draw = {
            param($g, $f)
            Draw-Arrow $g 'iron' 1.25 2 1.5
            $d = New-DropPath 24 25 3.3
            Draw-Plate $g $d $BloodTop $BloodBot $Bone 2.6 0.8
            $d.Dispose()
        } }
    'person' = @{ Hot = @(2.0, 1.5); Draw = {
            param($g, $f)
            Draw-Arrow $g 'iron' 1.25 2 1.5
            $p = New-Object Drawing.Drawing2D.GraphicsPath
            $p.AddEllipse([single]21.6, [single]15.6, [single]5.2, [single]5.2)
            $p.AddArc([single]19.2, [single]21.6, [single]10, [single]10, [single]180, [single]180)
            $p.CloseFigure()
            Draw-Plate $g $p $Bone $BoneDeep $Brass 2.6 0.7
            $p.Dispose()
        } }
}

# ------------------------------------------------------------------ CUR / ANI writers
function Get-DibBytes([Drawing.Bitmap]$bmp) {
    $w = $bmp.Width; $h = $bmp.Height
    $rect = New-Object Drawing.Rectangle 0, 0, $w, $h
    $data = $bmp.LockBits($rect, [Drawing.Imaging.ImageLockMode]::ReadOnly, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $stride = $data.Stride
    $raw = New-Object byte[] ($stride * $h)
    [Runtime.InteropServices.Marshal]::Copy($data.Scan0, $raw, 0, $raw.Length)
    $bmp.UnlockBits($data)

    $maskStride = [int]([math]::Ceiling($w / 32.0)) * 4
    $mask = New-Object byte[] ($maskStride * $h)
    for ($y = 0; $y -lt $h; $y++) {
        $row = $h - 1 - $y
        $base = $y * $stride
        for ($x = 0; $x -lt $w; $x++) {
            if ($raw[$base + $x * 4 + 3] -eq 0) {
                $i = $row * $maskStride + ($x -shr 3)
                $mask[$i] = $mask[$i] -bor (0x80 -shr ($x -band 7))
            }
        }
    }

    $ms = New-Object IO.MemoryStream
    $bw = New-Object IO.BinaryWriter $ms
    $bw.Write([int32]40); $bw.Write([int32]$w); $bw.Write([int32]($h * 2))
    $bw.Write([uint16]1); $bw.Write([uint16]32); $bw.Write([int32]0)
    $bw.Write([int32]($w * $h * 4 + $mask.Length))
    $bw.Write([int32]0); $bw.Write([int32]0); $bw.Write([int32]0); $bw.Write([int32]0)
    for ($y = $h - 1; $y -ge 0; $y--) { $bw.Write($raw, $y * $stride, $w * 4) }
    $bw.Write($mask)
    $bw.Flush()
    return , $ms.ToArray()
}

function New-CurBytes($images) {
    $dibs = New-Object 'System.Collections.Generic.List[byte[]]'
    foreach ($im in $images) { $dibs.Add((Get-DibBytes $im.Bmp)) }
    $ms = New-Object IO.MemoryStream
    $bw = New-Object IO.BinaryWriter $ms
    $bw.Write([uint16]0); $bw.Write([uint16]2); $bw.Write([uint16]$images.Count)
    $offset = 6 + 16 * $images.Count
    for ($i = 0; $i -lt $images.Count; $i++) {
        $w = $images[$i].Bmp.Width
        $dim = if ($w -ge 256) { 0 } else { $w }
        $bw.Write([byte]$dim); $bw.Write([byte]$dim); $bw.Write([byte]0); $bw.Write([byte]0)
        $bw.Write([uint16]$images[$i].HX); $bw.Write([uint16]$images[$i].HY)
        $bw.Write([uint32]$dibs[$i].Length); $bw.Write([uint32]$offset)
        $offset += $dibs[$i].Length
    }
    foreach ($d in $dibs) { $bw.Write($d) }
    $bw.Flush()
    return , $ms.ToArray()
}

function Write-Ani([string]$path, $frames, [int]$jiffies) {
    $ascii = [Text.Encoding]::ASCII
    $list = New-Object IO.MemoryStream
    $lw = New-Object IO.BinaryWriter $list
    $lw.Write($ascii.GetBytes('fram'))
    foreach ($f in $frames) {
        $lw.Write($ascii.GetBytes('icon')); $lw.Write([uint32]$f.Length); $lw.Write($f)
        if ($f.Length % 2) { $lw.Write([byte]0) }
    }
    $lw.Flush()
    $listBytes = $list.ToArray()

    $ms = New-Object IO.MemoryStream
    $bw = New-Object IO.BinaryWriter $ms
    $bw.Write($ascii.GetBytes('RIFF'))
    $bw.Write([uint32](4 + (8 + 36) + (8 + $listBytes.Length)))
    $bw.Write($ascii.GetBytes('ACON'))
    $bw.Write($ascii.GetBytes('anih')); $bw.Write([uint32]36)
    $bw.Write([uint32]36)               # cbSize
    $bw.Write([uint32]$frames.Count)    # nFrames
    $bw.Write([uint32]$frames.Count)    # nSteps
    $bw.Write([uint32]0); $bw.Write([uint32]0); $bw.Write([uint32]0); $bw.Write([uint32]0)
    $bw.Write([uint32]$jiffies)         # iDispRate (1/60 s)
    $bw.Write([uint32]1)                # AF_ICON
    $bw.Write($ascii.GetBytes('LIST')); $bw.Write([uint32]$listBytes.Length); $bw.Write($listBytes)
    $bw.Flush()
    [IO.File]::WriteAllBytes($path, $ms.ToArray())
}

function Render-Cursor($def, [int]$size, [int]$frame) {
    $cv = New-Canvas $size
    & $def.Draw $cv.G $frame
    $cv.G.Dispose()
    $k = $size / 32.0
    return @{ Bmp = $cv.Bmp; HX = [int][math]::Floor($def.Hot[0] * $k); HY = [int][math]::Floor($def.Hot[1] * $k) }
}

# ------------------------------------------------------------------ build cursors
$Sizes = 32, 48, 64, 96
$previewBitmaps = [ordered]@{}
foreach ($name in $Cursors.Keys) {
    $def = $Cursors[$name]
    $frames = if ($def.Frames) { $def.Frames } else { 1 }
    $frameFiles = @()
    for ($f = 0; $f -lt $frames; $f++) {
        $images = @(foreach ($s in $Sizes) { Render-Cursor $def $s $f })
        $frameFiles += , (New-CurBytes $images)
        if ($f -eq 0) { $previewBitmaps[$name] = (Render-Cursor $def 64 0).Bmp }
        foreach ($im in $images) { $im.Bmp.Dispose() }
    }
    if ($frames -gt 1) {
        Write-Ani (Join-Path $CurDir "$name.ani") $frameFiles 5
        Write-Host "  cursor  $name.ani  ($frames frames)"
    } else {
        [IO.File]::WriteAllBytes((Join-Path $CurDir "$name.cur"), $frameFiles[0])
        Write-Host "  cursor  $name.cur"
    }
}

# Preview sheet: every cursor at 64 px on a dark strip and a light strip.
$cols = $previewBitmaps.Count
$sheet = New-Object Drawing.Bitmap (($cols * 80) + 16), 176
$sg = [Drawing.Graphics]::FromImage($sheet)
$sg.Clear((C '0B0909'))
$light = New-Object Drawing.SolidBrush (C 'E8E2D4')
$sg.FillRectangle($light, 0, 88, $sheet.Width, 88)
$i = 0
foreach ($bmp in $previewBitmaps.Values) {
    $sg.DrawImage($bmp, 16 + $i * 80, 12, 64, 64)
    $sg.DrawImage($bmp, 16 + $i * 80, 100, 64, 64)
    $i++
}
$sg.Dispose()
$sheet.Save((Join-Path $OutDir 'preview-cursors.png'), [Drawing.Imaging.ImageFormat]::Png)
$sheet.Dispose()

# ------------------------------------------------------------------ Start button emblem
# Drawn on the same 32-unit grid, supersampled 4x and scaled down for smooth curves.
function Render-Emblem([string]$state, [string]$file) {
    $final = 96; $super = $final * 4
    $cv = New-Canvas $super
    $g = $cv.G
    # Grow the emblem around the centre so it reads at taskbar size.
    $g.TranslateTransform([single]16, [single]16)
    $g.ScaleTransform([single]1.17, [single]1.17)
    $g.TranslateTransform([single]-16, [single]-16)

    if ($state -ne 'normal') {
        $glow = New-Object Drawing.Drawing2D.GraphicsPath
        $glow.AddEllipse([single]2, [single]2, [single]28, [single]28)
        $pg = New-Object Drawing.Drawing2D.PathGradientBrush $glow
        $alpha = if ($state -eq 'active') { 150 } else { 95 }
        $pg.CenterColor = C 'B3242B' $alpha
        $pg.SurroundColors = [Drawing.Color[]]@((C 'B3242B' 0))
        $g.FillPath($pg, $glow)
        $pg.Dispose(); $glow.Dispose()
    }

    $ring = switch ($state) { 'hover' { $BrassLight } 'active' { $Blood } default { $Brass } }
    Draw-Circle $g (C '0A0707' 200) 16 16 9.4 2.6
    Draw-Circle $g $ring 16 16 9.4 1.15
    foreach ($a in 0, 90, 180, 270) {
        $rad = $a * [math]::PI / 180
        $sx = 16 + 9.4 * [math]::Cos($rad); $sy = 16 + 9.4 * [math]::Sin($rad)
        $stud = New-PolyPath @($sx, ($sy - 1.3), ($sx + 1.3), $sy, $sx, ($sy + 1.3), ($sx - 1.3), $sy)
        $br = New-Object Drawing.SolidBrush $ring; $g.FillPath($br, $stud); $br.Dispose()
        $pen = New-RoundPen (C '0A0707' 200) 0.5; $g.DrawPath($pen, $stud); $pen.Dispose()
        $stud.Dispose()
    }

    # Crescent: a disc with an offset disc cut away (clip edges are smoothed by the supersampling).
    $outer = New-Object Drawing.Drawing2D.GraphicsPath
    $outer.AddEllipse([single](15 - 6.6), [single](16.6 - 6.6), [single]13.2, [single]13.2)
    $cut = New-Object Drawing.Drawing2D.GraphicsPath
    $cut.AddEllipse([single](17.9 - 5.7), [single](14.5 - 5.7), [single]11.4, [single]11.4)
    $region = New-Object Drawing.Region $outer
    $region.Exclude($cut)
    $g.Clip = $region
    $br = New-VGradient $outer (C 'F2E8D2') (C 'B5A585')
    $g.FillPath($br, $outer); $br.Dispose()
    $g.ResetClip()

    $drop = New-DropPath 18.6 17.4 2.15 2.35
    Draw-Plate $g $drop $BloodTop $BloodBot (C 'E6DAC0' 140) 1.0 0.35
    $outer.Dispose(); $cut.Dispose(); $region.Dispose(); $drop.Dispose()
    $g.Dispose()

    $out = New-Object Drawing.Bitmap $final, $final, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $og = [Drawing.Graphics]::FromImage($out)
    $og.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $og.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $og.CompositingQuality = [Drawing.Drawing2D.CompositingQuality]::HighQuality
    $og.Clear([Drawing.Color]::Transparent)
    $og.DrawImage($cv.Bmp, 0, 0, $final, $final)
    $og.Dispose(); $cv.Bmp.Dispose()
    $out.Save((Join-Path $OutDir $file), [Drawing.Imaging.ImageFormat]::Png)
    $out.Dispose()
    Write-Host "  emblem  $file"
}

Render-Emblem 'normal' 'start.png'
Render-Emblem 'hover'  'start-hover.png'
Render-Emblem 'active' 'start-active.png'

Write-Host "Assets written to $OutDir"
