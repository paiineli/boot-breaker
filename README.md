<p align="center">
  <img src="preview.gif" alt="Boot Breaker Bot" width="520">
</p>

<p align="center">
  A tiny screen automation for the <b>Boot Breaker</b> minigame in Dota 2 Dark Carnival.<br>
  It launches the boot on its own and keeps the cart under it.
</p>

**// what it is**

Pure PowerShell, nothing to install. It finds the Dota 2 window, reads the screen, taps space to launch the boot and moves the cart to stay under it. It measures the play area by proportion, so it fits any resolution.

**// stack**

PowerShell · .NET System.Drawing · WinAPI (BitBlt capture · SendInput keys)

**// how it works**

The boot is the only object that is brown and moving, so it is found by color plus motion, which ignores the blue moon in the background and the static blocks. The cart is found by its strong red. Each frame the bot reads the boot position and steers the cart to sit under it.

**// how to use**

1. Open the Boot Breaker minigame in Dota 2 and stay on the game screen. Setting `fps_max 60` in the Dota console helps.
2. Double click `Start_BootBreaker.bat`.
3. Focus the Dota window. The bot taps space to launch the boot and then keeps the cart under it.
4. Press `END` to stop. It only acts while Dota is focused, so it never touches your keyboard when you tab to another window.

**// tuning**

Append any of these to the command:

`-DeadZone 14` how tightly the cart hugs the boot, lower is tighter
`-DiffThreshold 26` how easily the boot is detected, lower sees it more easily

Example: `powershell -ExecutionPolicy Bypass -File .\boot_breaker_bot.ps1 -DeadZone 10`

**// note**

Screen and input automation only. It does not inject into the game, modify game files or bypass anti cheat. It is a personal automation experiment for a custom minigame, provided as is.

**// license**

MIT
