# Build all Z-FontBuilder programs with PascalMake (pmmake) in the repository root.
#
# Requirements on PATH (or pass explicit paths):
#   - pmmake.exe (PascalMake)  -Pmmake <path>
#   - lazbuild.exe / fpc.exe from a Lazarus installation (pmmake invokes them)
#
# Output: demos/lazarus/Binary/zfontbuilder-cli.exe, zfontbuilder-mcp.exe, ZFontBuilderLab.exe
param(
  [string]$Pmmake = 'pmmake',
  [switch]$Rebuild,
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$script = Join-Path $repo 'pmmake.pms'
$args = @($script, '--build')
if ($Rebuild) { $args += '--rebuild' }
if ($DryRun) { $args = @($script, '--dry-run') }
Push-Location $repo
try {
  & $Pmmake @args
  $code = $LASTEXITCODE
} finally {
  Pop-Location
}
if ($code -ne 0) { Write-Host ("pmmake failed, exit=" + $code); exit $code }
Write-Host 'build OK'