<h1 align="center">clipboard2taildrop</h1>

<p align="center"><strong>Can't paste a screenshot over SSH?</strong><br>
Send it from Windows to the server running Codex CLI or Claude Code.</p>

<p align="center">
  <img alt="Windows 10 or 11" src="https://img.shields.io/badge/Windows-10%20%7C%2011-1769aa">
  <img alt="Windows PowerShell 5.1" src="https://img.shields.io/badge/PowerShell-5.1-3651a3">
  <img alt="Tailscale Taildrop" src="https://img.shields.io/badge/Tailscale-Taildrop-42475a">
  <img alt="Direct SSH" src="https://img.shields.io/badge/Direct-SSH-08795e">
</p>

<p align="center"><a href="#installation">Install</a> · <a href="#direct-ssh">Watch the SSH demo</a> · <a href="#troubleshooting">Troubleshooting</a></p>

![A Windows user captures a sunset, sends it with Ctrl+Shift+X and asks a remote agent to describe it.](docs/ctrl-shift-x-en.gif)

## How it works

1. **Capture** part of your screen with <kbd>Win</kbd> + <kbd>Shift</kbd> + <kbd>S</kbd> or copy any image.
2. **Send** it to your usual Tailscale device with <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>X</kbd>.
3. **Ask** your agent to retrieve it from Taildrop. Try “Check the screenshot I just sent via Tailscale. Why is the menu covering the search box?”

If your agent can't access Taildrop, [save the PNG yourself](#taildrop) or send it directly over SSH.

## Choose your workflow

| | Taildrop | Direct SSH |
|---|---|---|
| Best for | One regular destination | Switching between servers |
| Shortcut | **Ctrl+Shift+X** | **Ctrl+Alt+Shift+B** |
| Destination | Device chosen during setup | Host you enter each time |
| Delivery | Taildrop inbox | PNG in the server's `/tmp` |
| Clipboard after sending | Original image | Message with the remote path |

## Installation

You'll need Windows 10 or 11, Windows PowerShell 5.1, Git for cloning, and `tailscale.exe` on your `PATH`. Run `tailscale status` to find your destination device name.

> [!IMPORTANT]
> The installer creates both shortcuts and requires Tailscale and a device name even if you only plan to use SSH.

> [!WARNING]
> The shortcuts apply across Windows. **Ctrl+Shift+X** can take over the Extensions shortcut in VS Code. Check for conflicts before installing or [change the keys](#configuration) afterward.

### Install with an AI agent

Open the [installation prompt](PROMPT.md), review it, then copy the entire text into Codex CLI or Claude Code **on your Windows machine**. Include the five SHA-256 checksums. The prompt asks the agent to verify the files, review the scripts and ask for your device name before installing.

### Install manually

Clone the repository in PowerShell, then review the scripts.

```powershell
git clone https://github.com/flatplanetpl/clipboard2taildrop
Set-Location clipboard2taildrop
```

Run the installer and enter the device name when prompted.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

To supply the name directly, append `-Target device-name`, replacing `device-name` with your destination. The execution policy override applies only to that PowerShell process.

## Usage

### Taildrop

Both devices must be signed in to the same tailnet and eligible for Taildrop. Press **Ctrl+Shift+X**. A Windows notification confirms that Taildrop accepted the PNG. Your agent still needs access to the file.

To collect pending files yourself, open the destination directory **on the receiving server** and run:

```bash
tailscale file get .
```

Give the agent the saved image path and a task, such as “Compare this screenshot with our implementation. Which spacing values should change?”

### Direct SSH

![Press Ctrl+Alt+Shift+B, enter dev@atlas, select Send and paste the prepared image path into the remote session.](docs/ctrl-alt-shift-b-en.gif)

1. Press **Ctrl+Alt+Shift+B** and enter a host, `user@host` or an SSH config alias.
2. Confirm the destination and select **Send**. The shortcut can't detect your active Windows Terminal tab.
3. After the success message, paste into the agent session on that server. Add your question before submitting.

For example, add your question on the second line.

```text
Please review this image on the server: /tmp/clipboard-76be321d42124e0aa1586dfde3110fba.png
What caused the error in this screenshot?
```

<details>
<summary>SSH requirements and connection settings</summary>

Use the Windows OpenSSH client with a trusted host key and a login that works without prompting. Put ports, jump hosts and other connection settings in `%USERPROFILE%\.ssh\config`. The server needs a shell compatible with `sh`, a writable `/tmp` and an agent that can read the uploaded file.

</details>

## Configuration

- **Change the destination or update** — Run the installer again from the version you want. It replaces `%LOCALAPPDATA%\clipboard2taildrop`, writes the device name to `config.json` there and resets both Start menu shortcuts.
- **Change a shortcut** — In the Start menu folder, open the shortcut's **Properties**, select **Shortcut key** and press the new combination.

## Privacy and security

- **Taildrop** writes a temporary PNG on Windows and removes it after the transfer attempt. Files you collect on the receiving device stay there until removed.
- **SSH** encodes the PNG in memory and writes it to a unique file in `/tmp` with owner-only permissions (`600`). Delete it when finished or wait for the server to clear it. If the transfer fails, the image stays on your clipboard.

## Troubleshooting

<details>
<summary>Nothing happens when I press the shortcut</summary>

Copy an image, then launch the matching Start menu shortcut directly. If it works, [change the key combination](#configuration). If a Taildrop notification was hidden by Do Not Disturb, check Windows Notification Center.

</details>

<details>
<summary>Taildrop times out or the agent can't find my image</summary>

The sender times out after 60 seconds. Check `tailscale status` for the configured device and make sure it's online. After a successful send, [collect pending files](#taildrop) on the receiving device and give the agent the path.

</details>

<details>
<summary>SSH can't connect</summary>

Test the same host in PowerShell. Replace `dev@atlas` with your destination.

```powershell
ssh -o BatchMode=yes -o StrictHostKeyChecking=yes dev@atlas exit
```

If SSH reports a host key problem, verify the server's fingerprint with its administrator. If login requires a password or passphrase prompt, configure non-interactive authentication first.

</details>

## Uninstall

Run this from the cloned repository to remove both shortcuts and the local installation folder, including its configuration. Remote images remain on the receiving device.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\uninstall.ps1
```
