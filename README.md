<h1 align="center">
  <img src="docs/assets/icon.svg" alt="Boot Breaker" width="64" valign="middle" /> Boot Breaker
</h1>

<p align="center">
  <img src="https://img.shields.io/badge/PowerShell-08C?style=flat&logo=powershell&logoColor=white" alt="PowerShell" />
  <img src="https://img.shields.io/badge/C%23-08C?style=flat&logo=dotnet&logoColor=white" alt="C#" />
  <img src="https://img.shields.io/badge/Windows-4493F8?style=flat-square" alt="Platform: Windows" />
  <img src="https://img.shields.io/badge/Dota%202-Dark%20Carnival-4493F8?style=flat-square" alt="Game: Dota 2 Dark Carnival" />
</p>

<p align="center">
  <sub>English · <a href="docs/readme/README.pt.md">Português</a></sub>
</p>

<h2 align="center">The cart goes where the boot goes.</h2>

<p align="center">
  Boot Breaker plays the boot breaker minigame from Dota 2's Dark Carnival for you.
  It reads the board off your screen, launches the boot and keeps the cart under it.
  One PowerShell file, nothing to install, no game files touched.
</p>

<h3 align="center"><a href="https://www.youtube.com/watch?v=K_b3HQdfmjw"><ins>Watch it play</ins></a> &nbsp;·&nbsp; <a href="#getting-started"><ins>Get started →</ins></a></h3>

<p align="center">
  <img src="docs/assets/readme-hero.gif" alt="The bot steering the red cart left and right to keep it under a falling boot while blocks break" width="520" />
</p>

## Features

<table>
<tr>
<td width="50%" valign="middle">

### Three brown things, one boot

The blocks are brown but stand still. The moon moves but is blue. A pixel only counts when it is brown *and* changed since the last frame, which leaves the boot alone on the board.

</td>
<td width="50%">

<!-- TODO: capture a frame with the detected boot pixels highlighted over the board -->
<img src="docs/assets/readme-features/deteccao.png" alt="Board with the pixels detected as the boot highlighted, blocks and moon ignored" />

</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Follows, never predicts

Each frame it compares the boot's x with the cart's and holds `A` or `D` until the gap closes. The cart outruns the boot, so chasing cannot guess wrong.

</td>
<td width="50%">

<!-- TODO: capture the console status panel while tracking (Status, Bota, Carrinho, Loop) -->
<img src="docs/assets/readme-features/perseguicao.png" alt="Console panel showing the bot tracking the boot with its x and y and the held direction" />

</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Any resolution, zero calibration

Every measurement is a proportion of the game window, not a fixed pixel. Windowed, fullscreen, 1080p or 4K: same file, no setup step.

</td>
<td width="50%">

<!-- TODO: capture the game in a small window with the bot running, side by side with fullscreen -->
<img src="docs/assets/readme-features/resolucao.png" alt="The game running in a small window and in fullscreen with the bot tracking in both" />

</td>
</tr>
</table>

**Also in the box:**

- **Hands off when you alt tab**: it only acts while Dota is focused, so nothing gets typed into your other windows.
- **Launches by itself**: no boot in play, it taps space until one shows up.
- **Clean exit**: press `END` and every held key is released.
- **No footprint**: reads the screen and sends keystrokes. No process attach, no memory reads, no game files. Delete the folder to uninstall.

---

## Built with

<kbd><img src="https://cdn.simpleicons.org/powershell" width="16" valign="middle" /> PowerShell</kbd>&nbsp;
<kbd><img src="https://cdn.simpleicons.org/dotnet" width="16" valign="middle" /> C#</kbd>&nbsp;
<kbd>System.Drawing</kbd>&nbsp;
<kbd>WinAPI · BitBlt · SendInput</kbd>

## Getting started

You need Windows and Dota 2. Windows PowerShell 5.1 ships with Windows, so there is nothing else to install.

1. In Dota, bind a key to the console under Hotkeys and enable it under Advanced Options.
2. Open the console and lock the frame rate so the frames are steady enough to read:

   ```
   fps_max 60
   ```

3. [Download the zip](https://github.com/paiineli/boot-breaker/archive/refs/heads/main.zip) and extract it anywhere.
4. Right click `Start-BootBreaker.bat` and run it as administrator.
5. Open the boot breaker minigame, hit play and let go. Press `END` to stop.

### Tuning

Run the script directly to pass options:

```powershell
powershell -ExecutionPolicy Bypass -File .\Start-BootBreaker.ps1 -ZonaMorta 10
```

| Option | Default | Effect |
|---|---|---|
| `-ZonaMorta` | `14` | How tightly the cart hugs the boot. Lower is tighter. |
| `-LimiarDiferenca` | `26` | How easily the boot is detected. Lower sees it more easily. |
| `-Fps` | `60` | Loop rate. Match it to `fps_max`. |

## Development

```
Start-BootBreaker.ps1   the bot: window lookup, C# pixel reader, control loop
Start-BootBreaker.bat   double-click launcher
docs/                   README assets and translation
```

No build step. The C# class is compiled by `Add-Type` at startup; the script exits with "Janela do Dota 2 não encontrada" when the game is closed, which is a quick way to check it still compiles.
