# Smoke test for the built Z-FontBuilder binaries (run scripts/build.ps1 first).
#   1) zfontbuilder-cli --selfcheck
#   2) zfontbuilder-mcp initialize + tools/list + fontbuilder_selfcheck over stdio
# All temporary output stays inside the repository Temp folder and is removed afterwards.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$bin = Join-Path $repo 'demos\lazarus\Binary'
$cli = Join-Path $bin 'zfontbuilder-cli.exe'
$mcp = Join-Path $bin 'zfontbuilder-mcp.exe'
$fail = 0

if (-not (Test-Path $cli)) { Write-Host "missing $cli (build first)"; exit 2 }
if (-not (Test-Path $mcp)) { Write-Host "missing $mcp (build first)"; exit 2 }

Write-Host '--- cli --selfcheck'
& $cli --selfcheck
if ($LASTEXITCODE -ne 0) { Write-Host 'CLI SELFCHECK FAIL'; $fail++ } else { Write-Host 'CLI SELFCHECK OK' }

Write-Host '--- mcp stdio selfcheck'
$lines = @(
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"smoke","version":"1"}}}',
  '{"jsonrpc":"2.0","method":"notifications/initialized"}',
  '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}',
  '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"fontbuilder_selfcheck","arguments":{}}}'
)
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $mcp
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.UseShellExecute = $false
$p = [System.Diagnostics.Process]::Start($psi)
$p.StandardInput.Write(($lines -join "`n") + "`n")
$p.StandardInput.Close()
$out = $p.StandardOutput.ReadToEnd()
$p.WaitForExit()
$hasInit = $out -match '"serverInfo"'
$hasTools = $out -match 'fontbuilder_build_font'
$hasOk = $out -match '"selfcheck\\?":\\?"true'
Write-Host ("mcp exit=" + $p.ExitCode + " init=" + $hasInit + " tools=" + $hasTools + " selfcheck=" + $hasOk)
if ($p.ExitCode -ne 0 -or -not ($hasInit -and $hasTools -and $hasOk)) { Write-Host 'MCP SELFCHECK FAIL'; $fail++ } else { Write-Host 'MCP SELFCHECK OK' }

if ($fail -gt 0) { exit 1 }
Write-Host 'ALL SMOKE TESTS PASS'