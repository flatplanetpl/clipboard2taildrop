$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function Show-ResultNotification([string]$title, [string]$message) {
    [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
    [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null
    $xml = [Windows.Data.Xml.Dom.XmlDocument]::new()
    $safeTitle = [System.Security.SecurityElement]::Escape($title)
    $safeMessage = [System.Security.SecurityElement]::Escape($message)
    $xml.LoadXml("<toast><visual><binding template='ToastGeneric'><text>$safeTitle</text><text>$safeMessage</text></binding></visual></toast>")
    $toast = [Windows.UI.Notifications.ToastNotification]::new($xml)
    [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('Microsoft.Windows.Explorer').Show($toast)
}

function Send-TaildropFile([string]$tailscalePath, [string]$filePath, [string]$target) {
    $info = [System.Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $tailscalePath
    $info.Arguments = "file cp `"$filePath`" $($target):"
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $process = [System.Diagnostics.Process]::Start($info)
    try {
        $outputTask = $process.StandardOutput.ReadToEndAsync()
        $errorTask = $process.StandardError.ReadToEndAsync()
        if (-not $process.WaitForExit(60000)) {
            $process.Kill()
            throw "Transfer timed out after 60 seconds. Check that $target is online."
        }
        if ($process.ExitCode -ne 0) {
            $details = ($outputTask.Result + $errorTask.Result).Trim()
            throw "Transfer failed (exit code $($process.ExitCode)): $details"
        }
    } finally { $process.Dispose() }
}

$image = $null
$tempFile = $null
try {
    $config = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'config.json') | ConvertFrom-Json
    if ($config.target -notmatch '^[a-zA-Z0-9][a-zA-Z0-9.-]*$') { throw 'Invalid device name in config.json.' }
    $tailscale = Get-Command tailscale.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1
    if (-not [System.Windows.Forms.Clipboard]::ContainsImage()) { throw 'The clipboard contains no image. Take a screenshot and try again.' }
    $image = [System.Windows.Forms.Clipboard]::GetImage()
    if ($null -eq $image) { throw 'Could not read the image from the clipboard.' }
    $name = 'clipboard-{0}-{1}.png' -f (Get-Date -Format 'yyyyMMdd-HHmmss'), ([guid]::NewGuid().ToString('N').Substring(0, 8))
    $tempFile = Join-Path ([System.IO.Path]::GetTempPath()) $name
    $image.Save($tempFile, [System.Drawing.Imaging.ImageFormat]::Png)
    Send-TaildropFile $tailscale.Source $tempFile $config.target
    Show-ResultNotification 'clipboard2taildrop: image sent' "$name was sent to $($config.target)."
} catch {
    # A message box, not a toast: errors must stay visible even when notifications are off or fail.
    [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'clipboard2taildrop: error') | Out-Null
} finally {
    if ($null -ne $image) { $image.Dispose() }
    if ($null -ne $tempFile -and (Test-Path -LiteralPath $tempFile)) { Remove-Item -LiteralPath $tempFile -Force }
}
