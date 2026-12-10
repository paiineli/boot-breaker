<p align="center">
  <img src="boot.gif" alt="boot breaker" width="520">
</p>

<p align="center">
  a bot for the <b>boot breaker</b> minigame in dota 2 dark carnival.<br>
  it launches the boot and keeps the cart under it, on its own.
</p>

<p align="center">
  <a href="https://www.youtube.com/watch?v=K_b3HQdfmjw"><b>video walkthrough</b></a>
</p>

---

**// what it is**

one powershell file and a bat to start it. nothing to install, nothing to build, no dependency to download. it finds the dota 2 window, reads pixels off the screen, taps space to launch the boot and steers the cart to stay under it.

every measurement is a proportion of the game window rather than a fixed pixel, so the same file works at any resolution and at any window size, with no calibration step.

**// how it finds the boot**

the board is read from the screen, so the whole problem is telling three brown things apart.

- **the boot is brown and it moves.** the blocks are brown but stand still, the moon behind them moves but is blue. a pixel only counts when it changed since the last frame *and* falls in the brown range, which leaves the boot alone in the result
- **the cart is the strongest red on the board**, so color alone finds it, searched only in the bottom strip where nothing else lives
- **the golden ropes on both edges are cut out** before anything is measured. they sit close enough to brown to drag the average sideways
- the position is the average of every matching pixel instead of the first one found, so a stray pixel moves the target by almost nothing

**// how it plays**

each frame the bot compares the boot's x against the cart's x and holds `a` or `d` until the gap closes. no prediction, no trajectory math. the cart is fast enough that following beats leading, and following cannot be wrong about where the boot is headed.

a dead zone around zero keeps the cart from oscillating on top of the target, and the key is held down rather than tapped, which is what the game reads.

when no boot is in play the bot releases everything and taps space every few frames until one shows up.

the pixel work runs in a c# class compiled at startup, not in powershell. a per-pixel loop over the play area sixty times a second is not something the shell can keep up with.

**// how to use**

1. in dota, bind a key to the console under hotkeys and turn the console on under advanced options
2. open the console and type `fps_max 60`. it changes nothing about the game, it just keeps the frames steady enough to read
3. download this repository as a zip from the green **code** button and extract it anywhere
4. run `Start-BootBreaker.bat` as administrator, because windows blocks bat files otherwise
5. open the boot breaker minigame, hit play and leave it alone. the bot launches the boot and takes the cart from there
6. press `END` to stop

the bot only acts while dota is the focused window, so alt tabbing parks it. nothing is typed into whatever you switched to.

it collects nothing and sends nothing anywhere. when you are done, deleting the folder is the whole uninstall.

**// tuning**

append any of these to the command:

`-DeadZone 14` how tightly the cart hugs the boot, lower is tighter<br>
`-DiffThreshold 26` how easily the boot is detected, lower sees it more easily<br>
`-Fps 60` loop rate, match it to the game

```
powershell -ExecutionPolicy Bypass -File .\Start-BootBreaker.ps1 -DeadZone 10
```

**// what it does not do**

it reads the screen and sends keystrokes, the same two things any macro does. it does not attach to the game process, read its memory, touch a game file or go near anti cheat. the game does not know it exists, and the bot knows nothing about the game beyond what is on screen.

**// stack**

`PowerShell` · `C#` · `System.Drawing` · `WinAPI` · `BitBlt` · `SendInput`

**// license**

the unlicense. public domain, near enough. copy it, change it, ship it, sell it, no credit needed.

---

<p align="center">
  <sub>built by <a href="https://github.com/paiineli">paiineli</a>.</sub>
</p>
