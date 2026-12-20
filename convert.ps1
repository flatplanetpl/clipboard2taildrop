$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function Read-SshTarget {
    $form = [System.Windows.Forms.Form]::new()
    $form.Text = 'Send image over SSH'
    $form.Size = [System.Drawing.Size]::new(470, 160)
    $form.StartPosition = 'CenterScreen'
    $form.TopMost = $true
    $label = [System.Windows.Forms.Label]::new()
    $label.Text = 'Enter the server running your agent: host, user@host or an SSH config alias'
    $label.SetBounds(12, 12, 430, 25)
    $hostBox = [System.Windows.Forms.TextBox]::new()
    $hostBox.SetBounds(12, 40, 430, 25)
    $button = [System.Windows.Forms.Button]::new()
    $button.Text = 'Send'
    $button.SetBounds(340, 75, 100, 30)
    $button.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Controls.AddRange(@($label, $hostBox, $button))
    $form.AcceptButton = $button
    if ($form.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
    return $hostBox.Text.Trim()
}

function Send-SshImage([string]$target, [byte[]]$bytes, [string]$remotePath) {
    if ($target -notmatch '^([a-zA-Z0-9][a-zA-Z0-9._-]*@)?[a-zA-Z0-9][a-zA-Z0-9.-]*$') { throw 'Enter the SSH host as host, user@host or an SSH config alias.' }
    $info = [System.Diagnostics.ProcessStartInfo]::new()
    $info.FileName = Join-Path $env:SystemRoot 'System32\OpenSSH\ssh.exe'
    $info.Arguments = "-o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=yes $target `"umask 077; set -C; cat > $remotePath`""
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardInput = $true
    $info.RedirectStandardError = $true
    $process = [System.Diagnostics.Process]::Start($info)
    try {
        # Read stderr before writing: if ssh exits early, the write fails and stderr holds the reason.
        $errorTask = $process.StandardError.ReadToEndAsync()
        $writeError = $null
        try {
            $process.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
            $process.StandardInput.Close()
        } catch [System.IO.IOException] {
            $writeError = $_.Exception.Message
        }
        $process.WaitForExit()
        $errorText = $errorTask.Result.Trim()
        if ($process.ExitCode -ne 0) { throw "SSH transfer failed: $errorText" }
        if ($writeError) { throw "SSH transfer failed: $writeError" }
    } finally { $process.Dispose() }
}

$image = $null
$stream = $null
try {
    if (-not [System.Windows.Forms.Clipboard]::ContainsImage()) { throw 'The clipboard contains no image.' }
    $image = [System.Windows.Forms.Clipboard]::GetImage()
    if ($null -eq $image) { throw 'Could not read the image from the clipboard.' }
    $target = Read-SshTarget
    if ($null -eq $target) { exit 0 }
    $stream = [System.IO.MemoryStream]::new()
    $image.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
    $remotePath = '/tmp/clipboard-{0}.png' -f [guid]::NewGuid().ToString('N')
    Send-SshImage $target $stream.ToArray() $remotePath
    [System.Windows.Forms.Clipboard]::SetText("Please review this image on the server: $remotePath")
    [System.Windows.Forms.MessageBox]::Show('Image sent. Paste the clipboard text into the selected SSH session.', 'Image for your agent') | Out-Null
} catch {
    [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Image transfer failed') | Out-Null
    exit 1
} finally {
    if ($null -ne $stream) { $stream.Dispose() }
    if ($null -ne $image) { $image.Dispose() }
}
