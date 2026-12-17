# Packages the Windows release build (P9-03, docs/09): the Inno Setup
# installer and a portable zip, both in dist\.
#
# First build and fetch the bundled tools:
#
#   flutter build windows --release
#   dart run tools/fetch_tools.dart
#   pwsh tools/package_windows.ps1            # installer and zip
#   pwsh tools/package_windows.ps1 -NoInstaller
#
# Needs Inno Setup 6 (choco install innosetup) for the installer; -Iscc
# names ISCC.exe if it isn't in the usual place.
param(
  [string]$Version = '',
  [string]$Iscc = '',
  [switch]$NoInstaller
)
$ErrorActionPreference = 'Stop'

$Root = Split-Path -Parent $PSScriptRoot
$Release = Join-Path $Root 'build\windows\x64\runner\Release'
$Dist = Join-Path $Root 'dist'

if (-not $Version) {
  $line = Select-String -Path (Join-Path $Root 'pubspec.yaml') -Pattern '^version:\s*([0-9.]+)'
  if (-not $line) { throw 'No version in pubspec.yaml' }
  $Version = $line.Matches[0].Groups[1].Value
}
if (-not (Test-Path (Join-Path $Release 'lume.exe'))) {
  throw "No release build at $Release; run flutter build windows --release"
}
if (-not (Test-Path (Join-Path $Release 'tools'))) {
  Write-Warning 'No tools\ in the build; subtitle sync will look on PATH. Run dart run tools/fetch_tools.dart first.'
}

# Flutter apps need the Visual C++ runtime. Ship its DLLs beside lume.exe so
# Lume starts on a PC that never installed the redistributable.
foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
  $target = Join-Path $Release $dll
  if (-not (Test-Path $target)) {
    $source = Join-Path $env:WINDIR "System32\$dll"
    if (-not (Test-Path $source)) { throw "$dll not found in System32" }
    Copy-Item $source $target
  }
}

New-Item -ItemType Directory -Force -Path $Dist | Out-Null

# Portable zip: the build in a Lume folder, with the licence and notices.
$Stage = Join-Path $Root 'build\package-windows\Lume'
if (Test-Path $Stage) { Remove-Item -Recurse -Force $Stage }
New-Item -ItemType Directory -Force -Path $Stage | Out-Null
Copy-Item -Recurse (Join-Path $Release '*') $Stage
Copy-Item (Join-Path $Root 'LICENSE') (Join-Path $Stage 'LICENSE.txt')
Copy-Item (Join-Path $Root 'THIRD_PARTY_NOTICES.md') $Stage
$Zip = Join-Path $Dist "Lume-$Version-x64-portable.zip"
if (Test-Path $Zip) { Remove-Item -Force $Zip }
Compress-Archive -Path $Stage -DestinationPath $Zip
Write-Output $Zip

if ($NoInstaller) { return }
if (-not $Iscc) {
  $Iscc = Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'
}
if (-not (Test-Path $Iscc)) { throw "ISCC.exe not found at $Iscc; install Inno Setup 6" }
& $Iscc "/DAppVersion=$Version" (Join-Path $PSScriptRoot 'package_windows.iss')
if ($LASTEXITCODE -ne 0) { throw "Inno Setup failed ($LASTEXITCODE)" }
Write-Output (Join-Path $Dist "Lume-Setup-$Version-x64.exe")
