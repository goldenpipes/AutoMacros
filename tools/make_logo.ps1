# Draws the AutoMacros logo: "AutoMacros" in white Friz Quadrata (WoW's heading font)
# above a real Forever action bar (Attack, Heroic Strike, Whirlwind, Restore Health
# with its popout of healing potions, Haunch of Meat) captured in the UIForever
# simulator (tools\logo\bar-capture.png, transparent), on a darkened game screenshot
# (tools\logo\background.jpg; -Bg '' for none), in a white-rimmed panel.
# Fonts are found by the name inside the file; put them in tools\logo (git-ignored).
# Usage: & .\tools\make_logo.ps1 [out.png|out.tga] [size] [-Text "AutoMacros"] (| breaks a line) [-Font "Friz Quadrata*"]
#   [-Ink white|gold|yellow|parchment|orange|epic] [-Rim white|bronze] [-Layout top|side]
#   [-BarW 360] [-Box draw] (top layout: a drawn chat box) [-Bg file] [-BgX 0..1]
# Three logos: the default build is the README logo (docs/logo.png). Anything shown
# smaller than 40 px uses -Layout icon (Whirlwind and Restore Health with a potion above,
# in a dark white-rimmed square): the CurseForge avatar (releases\AutoMacros-logo.png 512)
# and the AddOn List icon (Media\AutoMacros.tga 64; a .tga is saved as uncompressed 32-bit
# with alpha, which WoW reads). Larger uses can take the transparent /amac version:
# -Bare -Layout side -Text /amac -Font 'Arial Narrow*' -CapW 406.
param([string]$Out = "docs\logo.png", [int]$Size = 512, [string]$Bg = "tools\logo\background.jpg", [double]$BgX = 0.55, [string]$Ink = "white", [string]$Text = "AutoMacros", [string]$Layout = "top", [int]$BarW = 404, [string]$Font = "Friz Quadrata*", [string]$Box = "", [string]$Rim = "white", [switch]$Bare, [int]$CapW = 0)

Add-Type -AssemblyName System.Drawing
$S = 512   # drawn at 512, scaled to $Size
$bmp = New-Object System.Drawing.Bitmap $Size, $Size
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.InterpolationMode = 'HighQualityBicubic'
$g.PixelOffsetMode = 'HighQuality'
$g.TextRenderingHint = 'AntiAliasGridFit'
$g.ScaleTransform($Size / $S, $Size / $S)

function C([int]$a, [int]$r, [int]$gg, [int]$b) { [System.Drawing.Color]::FromArgb($a, $r, $gg, $b) }

function RoundRect([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

if ($Layout -eq "icon") {
    $panel = RoundRect 8 8 496 496 80
    $g.FillPath((New-Object System.Drawing.SolidBrush (C 255 22 24 27)), $panel)
    $g.DrawPath((New-Object System.Drawing.Pen (C 255 238 238 238), 16), $panel)
    $cap = [System.Drawing.Image]::FromFile((Join-Path $PSScriptRoot "logo\bar-capture.png"))
    $src = New-Object System.Drawing.RectangleF 205, 252, 201, 200   # Whirlwind, Restore Health, the potion above it
    $w = 512 - 2 * 44; $k = $w / $src.Width
    $dw = $src.Width * $k; $dh = $src.Height * $k
    $g.DrawImage($cap, (New-Object System.Drawing.RectangleF ((512 - $dw) / 2), ((512 - $dh) / 2), $dw, $dh), $src, 'Pixel')
    $cap.Dispose()
} else {
# the panel: the game's dark background, a bronze rim like Forever's windows
$panel = RoundRect 3 3 506 506 40
$rect = New-Object System.Drawing.RectangleF 3, 3, 506, 506
$fill = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, (C 255 32 35 38), (C 255 14 16 18), 90
# -Bare: no panel, background or rim (transparent), the bar and text filling the square
if (-not $Bare) { $g.FillPath($fill, $panel) }
if (-not $Bare -and $Bg -and (Test-Path $Bg)) {
    # a game screenshot, cropped to a square (centered on $BgX, 0..1 across) and darkened so the bar and text stand out
    $shot = [System.Drawing.Image]::FromFile((Resolve-Path $Bg).Path)
    $side = [Math]::Min($shot.Width, $shot.Height)
    $sx = [Math]::Max(0, [Math]::Min($shot.Width - $side, $shot.Width * $BgX - $side / 2))
    $sy = ($shot.Height - $side) / 2
    $g.SetClip($panel)
    $g.DrawImage($shot, $rect, (New-Object System.Drawing.RectangleF $sx, $sy, $side, $side), 'Pixel')
    $shot.Dispose()
    $g.FillPath((New-Object System.Drawing.SolidBrush (C 70 0 0 0)), $panel)
    $vig = New-Object System.Drawing.Drawing2D.PathGradientBrush (RoundRect -60 -60 632 632 120)
    $vig.CenterColor = (C 0 0 0 0)
    $vig.SurroundColors = @((C 200 0 0 0))
    $g.FillPath($vig, $panel)
    $g.ResetClip()
}
# rim: white or bronze (dark edge, main band, thin inner line)
if ($Rim -eq "bronze") { $rc = @((C 255 42 28 12), (C 255 200 155 60), (C 255 110 79 28)) }
else { $rc = @((C 255 18 18 20), (C 255 238 238 238), (C 255 140 140 140)) }
if (-not $Bare) {
    $g.DrawPath((New-Object System.Drawing.Pen $rc[0], 10), $panel)
    $g.DrawPath((New-Object System.Drawing.Pen $rc[1], 5), $panel)
    $g.DrawPath((New-Object System.Drawing.Pen $rc[2], 1.5), (RoundRect 8 8 496 496 36))
}

# the captured bar, scaled to fit (510 x 455 at the game's own pixels)
$cap = [System.Drawing.Image]::FromFile((Join-Path $PSScriptRoot "logo\bar-capture.png"))
# top: the text across the top, the bar smaller below it; side: text left of the popout
# -CapW: use only the capture's left part (510 = all; 406 leaves out the meat)
$srcW = $(if ($CapW -gt 0) { $CapW } else { $cap.Width })
if ($Layout -eq "top") { $k = $BarW / $srcW } elseif ($Bare) { $k = [Math]::Min(506.0 / $srcW, 506.0 / $cap.Height) } else { $k = 440.0 / $srcW }
$cw = $srcW * $k; $ch = $cap.Height * $k
$cx = (512 - $cw) / 2
if ($Layout -eq "top") { $cy = 512 - $(if ($Bare) { 2 } else { 16 }) - $ch } elseif ($Bare) { $cy = (512 - $ch) / 2 } else { $cy = (512 - $ch) / 2 + 8 }
$g.DrawImage($cap, (New-Object System.Drawing.RectangleF $cx, $cy, $cw, $ch), (New-Object System.Drawing.RectangleF 0, 0, $srcW, $cap.Height), 'Pixel')

# "Auto" / "Macros" in the space above the first three buttons, left of the popout
# (in the capture: x 6..300, y 6..350; the bar's buttons are 97 px at a 100 px pitch)
$boxX = $cx + 8 * $k; $boxW = 292 * $k
$boxY = $cy + 30 * $k; $boxH = 300 * $k
# the game's own font, Friz Quadrata (loaded from where it is installed, never copied
# here). Files are checked by the name inside them: font replacers put other fonts
# under FRIZQT__.ttf. A copy in tools\logo (git-ignored) comes first.
$family = $null
$wow = "${env:ProgramFiles(x86)}\World of Warcraft"
$cands = @(Get-ChildItem $PSScriptRoot\logo -Include *.ttf, *.otf -Recurse -ErrorAction SilentlyContinue | ForEach-Object FullName)
$cands += @(Get-ChildItem "$env:WINDIR\Fonts", "$env:LOCALAPPDATA\Microsoft\Windows\Fonts" -Include *.ttf, *.otf -Recurse -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match 'friz' } | ForEach-Object FullName)
$cands += @(Get-ChildItem $wow -Filter 'frizqt*.ttf' -Recurse -Depth 5 -ErrorAction SilentlyContinue | ForEach-Object FullName)
foreach ($f in $cands) {
    $pc = New-Object System.Drawing.Text.PrivateFontCollection
    try { $pc.AddFontFile($f) } catch { continue }
    if ($pc.Families.Count -gt 0 -and $pc.Families[0].Name -like $Font) { $family = $pc.Families[0]; $fonts = $pc; "font: $f"; break }
}
if (-not $family) { Write-Warning "$Font not found, using Georgia"; $family = New-Object System.Drawing.FontFamily "Georgia" }
$fmt = New-Object System.Drawing.StringFormat
$fmt.Alignment = 'Center'
$fmt.LineAlignment = 'Center'
$path = New-Object System.Drawing.Drawing2D.GraphicsPath
# set both lines large, then scale them to fill the space left of the popout
$em = 100
$lines = $Text -split '\|'
for ($i = 0; $i -lt $lines.Count; $i++) { $path.AddString($lines[$i], $family, 0, $em, (New-Object System.Drawing.PointF 0, ($em * $i)), $fmt) }
$b = $path.GetBounds()
if ($Layout -eq "top" -and $Bare) { $areaL = 6; $areaR = 506; $areaT = 4; $areaB = $cy + 4 }
elseif ($Layout -eq "top") { $areaL = 26; $areaR = 486; $areaT = 26; $areaB = $cy - 2 }
elseif ($Bare) { $areaL = $cx + 4 * $k; $areaR = $cx + 300 * $k; $areaT = $cy + 20 * $k; $areaB = $cy + 344 * $k }
else { $areaL = 22; $areaR = $cx + 290 * $k; $areaT = 30; $areaB = $cy + 345 * $k }
$fit = [Math]::Min(($areaR - $areaL) / $b.Width, ($areaB - $areaT) / $b.Height)
$m0 = New-Object System.Drawing.Drawing2D.Matrix
$m0.Translate(($areaL + $areaR) / 2, ($areaT + $areaB) / 2)
$m0.Scale($fit, $fit)
$m0.Translate(-($b.X + $b.Width / 2), -($b.Y + $b.Height / 2))
$path.Transform($m0)

# the chat entry box with /amac typed in, drawn like the game's (its own texture is too
# small to scale up): stone frame, corner studs, black field, white text with a drop shadow
$chat = ($Layout -eq "top" -and $Box -eq "draw")
if ($chat) {
    $tb0 = $path.GetBounds()
    $th = 66; $tk = $th / $tb0.Height
    $tw = $tb0.Width * $tk
    $padL = 30; $padR = 46; $fh = 92                    # field: text height + room, like the game's
    $fw = $tw + $padL + $padR
    $fx = (512 - $fw) / 2; $fy = 36 + ($cy - 36 - 14 - $fh) / 2 + 6
    $fr = 13                                             # frame width around the field
    function Cut([float]$x, [float]$y, [float]$w, [float]$h, [float]$c) {
        $p = New-Object System.Drawing.Drawing2D.GraphicsPath
        $p.AddPolygon([System.Drawing.PointF[]]@(
            (New-Object System.Drawing.PointF ($x + $c), $y), (New-Object System.Drawing.PointF ($x + $w - $c), $y),
            (New-Object System.Drawing.PointF ($x + $w), ($y + $c)), (New-Object System.Drawing.PointF ($x + $w), ($y + $h - $c)),
            (New-Object System.Drawing.PointF ($x + $w - $c), ($y + $h)), (New-Object System.Drawing.PointF ($x + $c), ($y + $h)),
            (New-Object System.Drawing.PointF $x, ($y + $h - $c)), (New-Object System.Drawing.PointF $x, ($y + $c))))
        return $p
    }
    $ox = $fx - $fr; $oy = $fy - $fr; $ow = $fw + 2 * $fr; $oh = $fh + 2 * $fr
    # drop shadow, then the stone frame
    $sp2 = Cut ($ox + 4) ($oy + 6) $ow $oh 8
    $g.FillPath((New-Object System.Drawing.SolidBrush (C 140 0 0 0)), $sp2)
    $outer = Cut $ox $oy $ow $oh 8
    $stone = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.RectangleF $ox, $oy, $ow, $oh), (C 255 150 150 150), (C 255 60 60 62), 90
    $g.FillPath($stone, $outer)
    $g.DrawPath((New-Object System.Drawing.Pen (C 255 18 18 20), 3), $outer)
    $g.DrawPath((New-Object System.Drawing.Pen (C 200 215 215 215), 1.5), (Cut ($ox + 4) ($oy + 4) ($ow - 8) ($oh - 8) 6))
    $g.DrawPath((New-Object System.Drawing.Pen (C 255 40 40 42), 2), (Cut ($fx - 5) ($fy - 5) ($fw + 10) ($fh + 10) 5))
    # the field, with the thin light rim the game draws round it
    $field = Cut $fx $fy $fw $fh 4
    $g.FillPath((New-Object System.Drawing.SolidBrush (C 255 6 6 6)), $field)
    $g.DrawPath((New-Object System.Drawing.Pen (C 255 200 200 200), 2.5), $field)
    # corner studs: small beveled diamonds
    foreach ($pt in @(@(($ox + 2), ($oy + 2)), @(($ox + $ow - 2), ($oy + 2)), @(($ox + 2), ($oy + $oh - 2)), @(($ox + $ow - 2), ($oy + $oh - 2)))) {
        $s = 13; $px = $pt[0]; $py = $pt[1]
        $dp = New-Object System.Drawing.Drawing2D.GraphicsPath
        $dp.AddPolygon([System.Drawing.PointF[]]@((New-Object System.Drawing.PointF $px, ($py - $s)), (New-Object System.Drawing.PointF ($px + $s), $py),
            (New-Object System.Drawing.PointF $px, ($py + $s)), (New-Object System.Drawing.PointF ($px - $s), $py)))
        $db = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.RectangleF ($px - $s), ($py - $s), (2 * $s), (2 * $s)), (C 255 225 225 225), (C 255 55 55 58), 45
        $g.FillPath($db, $dp)
        $g.DrawPath((New-Object System.Drawing.Pen (C 255 15 15 15), 2), $dp)
        $g.FillEllipse((New-Object System.Drawing.SolidBrush (C 255 30 30 32)), ($px - 3), ($py - 3), 6, 6)
    }
    # the text, left-aligned in the field like typed chat
    $mt = New-Object System.Drawing.Drawing2D.Matrix
    $mt.Translate(($fx + $padL), ($fy + ($fh - $th) / 2))
    $mt.Scale($tk, $tk)
    $mt.Translate(-$tb0.X, -$tb0.Y)
    $path.Transform($mt)
    $ts = $path.Clone(); $mm = New-Object System.Drawing.Drawing2D.Matrix; $mm.Translate(3, 3); $ts.Transform($mm)
    $g.FillPath((New-Object System.Drawing.SolidBrush (C 255 0 0 0)), $ts)
    $g.FillPath((New-Object System.Drawing.SolidBrush (C 255 255 255 255)), $path)
    # the blinking text cursor
    $g.FillRectangle((New-Object System.Drawing.SolidBrush (C 255 255 255 255)), ($fx + $padL + $tw + 12), ($fy + 14), 3, ($fh - 28))
}
if (-not $chat) {
# shadow, dark outline, then the text color
$shadow = $path.Clone()
$m = New-Object System.Drawing.Drawing2D.Matrix
$m.Translate(3, 4)
$shadow.Transform($m)
$g.FillPath((New-Object System.Drawing.SolidBrush (C 160 0 0 0)), $shadow)
$outline = New-Object System.Drawing.Pen (C 255 20 12 4), 7
$outline.LineJoin = 'Round'
$g.DrawPath($outline, $path)
$tb = $path.GetBounds()
$gold = New-Object System.Drawing.Drawing2D.LinearGradientBrush $tb, (C 255 255 236 140), (C 255 214 150 30), 90
$blend = New-Object System.Drawing.Drawing2D.ColorBlend 3
# text colors, top to middle to bottom of the letters
$inks = @{
    gold      = @((C 255 255 240 160), (C 255 255 209 0), (C 255 196 130 20))
    yellow    = @((C 255 255 209 0), (C 255 255 209 0), (C 255 255 209 0))
    white     = @((C 255 255 255 255), (C 255 245 245 245), (C 255 200 200 200))
    parchment = @((C 255 255 248 225), (C 255 240 222 170), (C 255 200 170 110))
    orange    = @((C 255 255 210 120), (C 255 255 128 0), (C 255 200 80 0))
    epic      = @((C 255 230 170 255), (C 255 163 53 238), (C 255 110 30 170))
}
$blend.Colors = $inks[$Ink]
$blend.Positions = @(0.0, 0.5, 1.0)
$gold.InterpolationColors = $blend
$g.FillPath($gold, $path)
$g.DrawPath((New-Object System.Drawing.Pen (C 120 255 250 210), 1), $path)
}
$cap.Dispose()
}

$dir = Split-Path -Parent $Out
if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
$full = if ([System.IO.Path]::IsPathRooted($Out)) { $Out } else { [System.IO.Path]::GetFullPath((Join-Path (Get-Location) $Out)) }
$g.Dispose()
if ($full -match '\.tga$') {
    # TGA type 2: 18-byte header, then BGRA rows from the bottom up (descriptor 8 = 8 alpha bits)
    $r2 = New-Object System.Drawing.Rectangle 0, 0, $Size, $Size
    $data = $bmp.LockBits($r2, 'ReadOnly', [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $row = $Size * 4
    $px = New-Object byte[] ($row * $Size)
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $px, 0, $px.Length)
    $bmp.UnlockBits($data)
    $tga = New-Object System.IO.MemoryStream   # not $out: PowerShell names ignore case ($Out)
    $hdr = New-Object byte[] 18
    $hdr[2] = 2
    $hdr[12] = $Size -band 255; $hdr[13] = $Size -shr 8
    $hdr[14] = $Size -band 255; $hdr[15] = $Size -shr 8
    $hdr[16] = 32; $hdr[17] = 8
    $tga.Write($hdr, 0, 18)
    for ($y = $Size - 1; $y -ge 0; $y--) { $tga.Write($px, $y * $row, $row) }
    [System.IO.File]::WriteAllBytes($full, $tga.ToArray())
} else {
    $bmp.Save($full, [System.Drawing.Imaging.ImageFormat]::Png)
}
$bmp.Dispose()
"saved $full ($Size x $Size)"
