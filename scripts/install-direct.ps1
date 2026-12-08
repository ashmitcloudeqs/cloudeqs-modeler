# Direct install of /modeler without the plugin manager.
# Copies the command and the skill into your Claude user folder. Never overwrites.
# Usage (from the repository folder):  powershell -ExecutionPolicy Bypass -File scripts\install-direct.ps1
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$claude = Join-Path $HOME '.claude'
$cmdDir = Join-Path $claude 'commands'
$skillDir = Join-Path $claude 'skills'
New-Item -ItemType Directory -Force -Path $cmdDir, $skillDir | Out-Null
$cmdTarget = Join-Path $cmdDir 'modeler.md'
$skillTarget = Join-Path $skillDir 'data-modeling'
if ((Test-Path $cmdTarget) -or (Test-Path $skillTarget)) {
    Write-Error "Already installed ($cmdTarget or $skillTarget exists). Remove them first to reinstall."
}
Copy-Item -Recurse (Join-Path $repo 'skills\data-modeling') $skillTarget
(Get-Content (Join-Path $repo 'commands\modeler.md') -Raw) `
    -replace [regex]::Escape('(`modeler:data-modeling`)'), '(`data-modeling`)' `
    -replace 'of this plugin', 'of this setup' |
    Set-Content -Encoding utf8 $cmdTarget
Write-Host "Installed: $cmdTarget"
Write-Host "Installed: $skillTarget"
Write-Host "Restart Claude Code, then run /mcp to connect Notion and Linear."
