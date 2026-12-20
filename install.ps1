param([string]$Target)
$ErrorActionPreference = 'Stop'
if (-not $Target) { $Target = Read-Host 'Destination Tailscale device name' }
if ($Target -notmatch '^[a-zA-Z0-9][a-zA-Z0-9.-]*$') { throw 'Enter a valid Tailscale device name.' }
Get-Command tailscale.exe -CommandType Application -ErrorAction Stop | Out-Null
$installDir = Join-Path $env:LOCALAPPDATA 'clipboard2taildrop'
$linkPath = Join-Path ([Environment]::GetFolderPath('Programs')) 'clipboard2taildrop.lnk'
$convertLinkPath = Join-Path ([Environment]::GetFolderPath('Programs')) 'clipboard2taildrop SSH.lnk'
# Reinstalling replaces the previous version, so no stale files are left behind.
if (Test-Path -LiteralPath $installDir) { Remove-Item -LiteralPath $installDir -Recurse -Force }
New-Item -ItemType Directory -Path $installDir | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'send.ps1'), (Join-Path $PSScriptRoot 'launch.vbs'), (Join-Path $PSScriptRoot 'convert.ps1') -Destination $installDir
@{ target=$Target } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $installDir 'config.json') -Encoding UTF8
$shell = New-Object -ComObject WScript.Shell
$link = $shell.CreateShortcut($linkPath)
$link.TargetPath = Join-Path $env:SystemRoot 'System32\wscript.exe'
$link.Arguments = '"' + (Join-Path $installDir 'launch.vbs') + '" send.ps1'
$link.WorkingDirectory = $installDir
$link.Description = 'Send the clipboard image via Tailscale Taildrop'
$link.Hotkey = 'CTRL+SHIFT+X'
$link.Save()
$convertLink = $shell.CreateShortcut($convertLinkPath)
$convertLink.TargetPath = Join-Path $env:SystemRoot 'System32\wscript.exe'
$convertLink.Arguments = '"' + (Join-Path $installDir 'launch.vbs') + '" convert.ps1'
$convertLink.WorkingDirectory = $installDir
$convertLink.Description = 'Send the image over SSH and prepare a message for your agent'
$convertLink.Hotkey = 'CTRL+ALT+SHIFT+B'
$convertLink.Save()
Write-Host "Installed in: $installDir"
Write-Host "Press Ctrl+Shift+X to send an image to $Target"
Write-Host 'Press Ctrl+Alt+Shift+B to send an image to your agent over SSH.'
Write-Host 'Run this on the receiving server: tailscale file get .'
