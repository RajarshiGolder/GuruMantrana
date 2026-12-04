# Builds the Mantrana web app for release and (optionally) publishes it to
# Firebase Hosting.
#
#   .\tools\release-web.ps1                    # checks + build only (build\web)
#   .\tools\release-web.ps1 -Preview           # + a private preview link (expires in 7 days)
#   .\tools\release-web.ps1 -Deploy            # + publish to the live site
#   .\tools\release-web.ps1 -Deploy -SiteKey 6Lc...   # with App Check (reCAPTCHA v3)
#
# The site key can also come from the RECAPTCHA_SITE_KEY environment variable.
param(
  [switch]$Deploy,
  [switch]$Preview,
  [string]$SiteKey = $env:RECAPTCHA_SITE_KEY,
  [string]$Project = 'mantrana-71007',
  [switch]$SkipChecks
)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)

function Step($text) { Write-Host "`n== $text" -ForegroundColor Cyan }

if (-not $SkipChecks) {
  Step 'Analyzer'
  flutter analyze
  if ($LASTEXITCODE -ne 0) { throw 'flutter analyze found problems; fix them before releasing.' }
  Step 'Tests'
  flutter test
  if ($LASTEXITCODE -ne 0) { throw 'Some tests failed; fix them before releasing.' }
}

Step 'Release build'
$buildArgs = @('build', 'web', '--release')
if ($SiteKey) {
  $buildArgs += "--dart-define=RECAPTCHA_SITE_KEY=$SiteKey"
  Write-Host 'App Check: on (reCAPTCHA v3)'
} else {
  Write-Host 'App Check: off (no site key given)' -ForegroundColor Yellow
}
flutter @buildArgs
if ($LASTEXITCODE -ne 0) { throw 'The web build failed.' }
$size = (Get-ChildItem build\web -Recurse -File | Measure-Object Length -Sum).Sum / 1MB
Write-Host ("Built build\web ({0:N1} MB)" -f $size)

if ($Preview) {
  Step 'Publishing a private preview link'
  firebase hosting:channel:deploy preview --expires 7d --project $Project
} elseif ($Deploy) {
  Step 'Publishing to the live site'
  firebase deploy --only hosting --project $Project
  Write-Host "Live at https://$Project.web.app" -ForegroundColor Green
} else {
  Write-Host "`nNot published. Run again with -Preview or -Deploy to publish."
}
