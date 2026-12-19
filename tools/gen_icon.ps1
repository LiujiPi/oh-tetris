Add-Type -AssemblyName System.Drawing

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $root) { $root = (Get-Location).Path }

$S = 1024
$cell = 200
$gap = 16
$radius = 32

$bgColors = @(
  [System.Drawing.Color]::FromArgb(255, 36, 27, 77),
  [System.Drawing.Color]::FromArgb(255, 16, 18, 43),
  [System.Drawing.Color]::FromArgb(255, 7, 8, 16)
)

$blockColors = @(
  [System.Drawing.Color]::FromArgb(255, 216, 180, 254),
  [System.Drawing.Color]::FromArgb(255, 168, 85, 247),
  [System.Drawing.Color]::FromArgb(255, 76, 29, 149)
)

function New-Canvas([int]$size) {
  $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
  return @{ Bitmap = $bmp; Graphics = $g }
}

function New-RoundedPath([single]$x, [single]$y, [single]$w, [single]$h, [single]$r) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = $r * 2
  $p.AddArc($x, $y, $d, $d, 180, 90)
  $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
  $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
  $p.CloseFigure()
  return $p
}

function New-GradientBrush([single]$x, [single]$y, [single]$w, [single]$h, $colors) {
  $rect = New-Object System.Drawing.RectangleF([single]$x, [single]$y, [single]$w, [single]$h)
  $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, $colors[0], $colors[2], [single]45)
  $blend = New-Object System.Drawing.Drawing2D.ColorBlend(3)
  $blend.Colors = [System.Drawing.Color[]]$colors
  $blend.Positions = [single[]]@(0, 0.55, 1)
  $brush.InterpolationColors = $blend
  return $brush
}

function Draw-BackgroundContent($g) {
  $brush = New-GradientBrush 0 0 $S $S $bgColors
  $rect = New-Object System.Drawing.Rectangle(0, 0, $S, $S)
  $g.FillRectangle($brush, $rect)
  $brush.Dispose()

  $washRect = New-Object System.Drawing.Rectangle(0, 0, 1024, 1024)
  $wash = New-Object System.Drawing.Drawing2D.LinearGradientBrush($washRect, [System.Drawing.Color]::FromArgb(38, 124, 58, 237), [System.Drawing.Color]::FromArgb(0, 124, 58, 237), [single]90)
  $g.FillRectangle($wash, $washRect)
  $wash.Dispose()

  $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(9, 255, 255, 255), [single]2)
  for ($x = 0; $x -le $S; $x += 128) {
    $g.DrawLine($pen, [single]$x, [single]0, [single]$x, [single]$S)
  }
  for ($y = 0; $y -le $S; $y += 128) {
    $g.DrawLine($pen, [single]0, [single]$y, [single]$S, [single]$y)
  }
  $pen.Dispose()
}

function Draw-BlockShadow($g, [single]$x, [single]$y, [single]$size) {
  $brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(58, 3, 2, 16))
  $p1 = New-RoundedPath $x ($y + 14) $size $size $radius
  $g.FillPath($brush, $p1)
  $p1.Dispose()
  $p2 = New-RoundedPath $x ($y + 8) $size $size $radius
  $g.FillPath($brush, $p2)
  $p2.Dispose()
  $brush.Dispose()
}

function Draw-Block($g, [single]$x, [single]$y, [single]$size) {
  $path = New-RoundedPath $x $y $size $size $radius
  $brush = New-GradientBrush $x $y $size $size $blockColors
  $g.FillPath($brush, $path)
  $brush.Dispose()

  $state = $g.Save()
  $g.SetClip($path)
  $shadeRect = New-Object System.Drawing.RectangleF([single]$x, [single]($y + $size * 0.52), [single]$size, [single]($size * 0.48))
  $shadeBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($shadeRect, [System.Drawing.Color]::FromArgb(0, 43, 8, 76), [System.Drawing.Color]::FromArgb(96, 43, 8, 76), [single]90)
  $g.FillRectangle($shadeBrush, $shadeRect)
  $shadeBrush.Dispose()
  $g.Restore($state)

  $highlight = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(125, 255, 255, 255), [single]5)
  $highlight.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
  $highlight.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
  $g.DrawLine($highlight, [single]($x + $radius + 2), [single]($y + 7), [single]($x + $size - $radius - 2), [single]($y + 7))
  $highlight.Dispose()

  $rim = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(96, 214, 200, 255), [single]2.5)
  $g.DrawPath($rim, $path)
  $rim.Dispose()
  $path.Dispose()
}

function Draw-TPiece($g) {
  $pieceW = 3 * $cell + 2 * $gap
  $pieceH = 2 * $cell + $gap
  $x0 = [single]((1024 - $pieceW) / 2)
  $y0 = [single]((1024 - $pieceH) / 2)
  $step = [single]($cell + $gap)
  $cells = @(@(0, 0), @(0, 1), @(0, 2), @(1, 1))
  foreach ($c in $cells) {
    Draw-BlockShadow $g ([single]($x0 + $c[1] * $step)) ([single]($y0 + $c[0] * $step)) ([single]$cell)
  }
  foreach ($c in $cells) {
    $bx = [single]($x0 + $c[1] * $step)
    $by = [single]($y0 + $c[0] * $step)
    Draw-Block $g $bx $by ([single]$cell)
  }
}

$appMedia = Join-Path $root 'AppScope\resources\base\media'
$entryMedia = Join-Path $root 'entry\src\main\resources\base\media'
New-Item -ItemType Directory -Path $appMedia -Force | Out-Null
New-Item -ItemType Directory -Path $entryMedia -Force | Out-Null

$bgPath = Join-Path $appMedia 'background.png'
$fgPath = Join-Path $appMedia 'foreground.png'
$startPath = Join-Path $entryMedia 'startIcon.png'

$c = New-Canvas $S
Draw-BackgroundContent $c.Graphics
$c.Bitmap.Save($bgPath, [System.Drawing.Imaging.ImageFormat]::Png)
$c.Graphics.Dispose()
$c.Bitmap.Dispose()

$c = New-Canvas $S
Draw-TPiece $c.Graphics
$c.Bitmap.Save($fgPath, [System.Drawing.Imaging.ImageFormat]::Png)
$c.Graphics.Dispose()
$c.Bitmap.Dispose()

$c = New-Canvas $S
$outer = New-RoundedPath 0 0 $S $S 232
$c.Graphics.SetClip($outer)
Draw-BackgroundContent $c.Graphics
Draw-TPiece $c.Graphics
$c.Graphics.ResetClip()
$rim = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(150, 168, 85, 247), [single]3)
$c.Graphics.DrawPath($rim, $outer)
$rim.Dispose()
$outer.Dispose()
$c.Bitmap.Save($startPath, [System.Drawing.Imaging.ImageFormat]::Png)
$c.Graphics.Dispose()
$c.Bitmap.Dispose()

Copy-Item -LiteralPath $bgPath -Destination (Join-Path $entryMedia 'background.png') -Force
Copy-Item -LiteralPath $fgPath -Destination (Join-Path $entryMedia 'foreground.png') -Force

Write-Output "icon generated:"
Write-Output $bgPath
Write-Output $fgPath
Write-Output $startPath
