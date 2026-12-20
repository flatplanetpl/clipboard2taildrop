$ErrorActionPreference = 'Stop'
$installDir = Join-Path $env:LOCALAPPDATA 'clipboard2taildrop'
$linkPath = Join-Path ([Environment]::GetFolderPath('Programs')) 'clipboard2taildrop.lnk'
$convertLinkPath = Join-Path ([Environment]::GetFolderPath('Programs')) 'clipboard2taildrop SSH.lnk'
foreach ($path in @($linkPath, $convertLinkPath, $installDir)) {
    if (Test-Path -LiteralPath $path) {
        Remove-Item -LiteralPath $path -Recurse -Force
        Write-Host "Removed: $path"
    }
}
