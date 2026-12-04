# Makes every icon size (browser tab, web app, Android, iOS, start screens)
# from MantranaLogo.png. Run again after changing the logo:
#   powershell -ExecutionPolicy Bypass -File tools\make-logo-icons.ps1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
$src = [System.Drawing.Bitmap]::FromFile((Join-Path $root 'MantranaLogo.png'))
# The drawing without its empty border, as a square.
$crop = New-Object System.Drawing.Rectangle 60, 45, 1160, 1185

# $logo: the part of the icon the logo fills. $back: none, full, or rounded.
function Save-Icon([string]$path, [int]$size, [double]$logo, [string]$back) {
  $file = Join-Path $root $path
  New-Item -ItemType Directory -Force (Split-Path -Parent $file) | Out-Null
  # iOS needs icons without transparency.
  $format = if ($back -eq 'full') { [System.Drawing.Imaging.PixelFormat]::Format24bppRgb } else { [System.Drawing.Imaging.PixelFormat]::Format32bppArgb }
  $bmp = New-Object System.Drawing.Bitmap $size, $size, $format
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.InterpolationMode = 'HighQualityBicubic'
  $g.PixelOffsetMode = 'HighQuality'
  if ($back -eq 'full') { $g.Clear([System.Drawing.Color]::White) }
  if ($back -eq 'rounded') {
    $r = [Math]::Max(2, $size * 0.44)
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $e = $size - $r
    $p.AddArc(0, 0, $r, $r, 180, 90); $p.AddArc($e, 0, $r, $r, 270, 90)
    $p.AddArc($e, $e, $r, $r, 0, 90); $p.AddArc(0, $e, $r, $r, 90, 90)
    $p.CloseFigure()
    $g.FillPath([System.Drawing.Brushes]::White, $p)
  }
  $h = $size * $logo
  $w = $h * $crop.Width / $crop.Height
  $dest = New-Object System.Drawing.RectangleF (($size - $w) / 2), (($size - $h) / 2), $w, $h
  $from = New-Object System.Drawing.RectangleF $crop.X, $crop.Y, $crop.Width, $crop.Height
  $g.DrawImage($src, $dest, $from, [System.Drawing.GraphicsUnit]::Pixel)
  $g.Dispose()
  $bmp.Save($file, [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
}

# In the app (menus, headers) and the web loading screen.
Save-Icon 'assets\logo_small.png' 256 1.0 'none'
Save-Icon 'web\icons\logo.png' 256 1.0 'none'
# Browser tab: a white tile keeps the black lines visible on dark tabs.
Save-Icon 'web\favicon.png' 48 0.94 'rounded'
Save-Icon 'web\icons\Icon-192.png' 192 0.86 'rounded'
Save-Icon 'web\icons\Icon-512.png' 512 0.86 'rounded'
Save-Icon 'web\icons\apple-touch-icon.png' 180 0.8 'full'
Save-Icon 'web\icons\Icon-maskable-192.png' 192 0.6 'full'
Save-Icon 'web\icons\Icon-maskable-512.png' 512 0.6 'full'
# Android.
$res = 'android\app\src\main\res'
foreach ($d in @(@('mdpi', 48), @('hdpi', 72), @('xhdpi', 96), @('xxhdpi', 144), @('xxxhdpi', 192))) {
  Save-Icon "$res\mipmap-$($d[0])\ic_launcher.png" $d[1] 0.82 'rounded'
  Save-Icon "$res\mipmap-$($d[0])\launch_image.png" ($d[1] * 3) 1.0 'none'
}
# iOS.
$ios = 'ios\Runner\Assets.xcassets'
Get-ChildItem (Join-Path $root "$ios\AppIcon.appiconset") -Filter *.png | ForEach-Object {
  if ($_.Name -match 'App-([\d.]+)x[\d.]+@(\d)x') {
    Save-Icon "$ios\AppIcon.appiconset\$($_.Name)" ([int]([double]$Matches[1] * [int]$Matches[2])) 0.82 'full'
  }
}
Save-Icon "$ios\LaunchImage.imageset\LaunchImage.png" 168 1.0 'none'
Save-Icon "$ios\LaunchImage.imageset\LaunchImage@2x.png" 336 1.0 'none'
Save-Icon "$ios\LaunchImage.imageset\LaunchImage@3x.png" 504 1.0 'none'
$src.Dispose()
Write-Host 'Icons made.'
