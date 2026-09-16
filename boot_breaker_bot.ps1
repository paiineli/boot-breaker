<#
=====================================================================
  BOOT BREAKER BOT   for Dota 2 Dark Carnival ("Quebra-Botas")
  Pure PowerShell. Nothing to install.

  It finds the Dota 2 window, reads the screen, taps space to launch
  the boot by itself and keeps the cart under it.

  Run   right click Start_BootBreaker.bat and run it as administrator,
        because Windows blocks bat files otherwise. Or, from a shell:
        powershell -ExecutionPolicy Bypass -File .\boot_breaker_bot.ps1
  Stop  press END (or close the window)
=====================================================================
#>

param(
    [int]$DeadZone      = 14,   # how tightly the cart hugs the boot
    [int]$DiffThreshold = 26,   # how easily the boot is detected
    [int]$Fps           = 60,   # loop rate (set fps_max 60 in Dota too)

    # Play area proportions inside the Dota window. Width comes from the
    # window HEIGHT and is centered, so it fits any resolution.
    [double]$BoardWByH  = 0.614,
    [double]$BoardTopF  = 0.160,
    [double]$BoardHByH  = 0.765,
    [double]$PlayTopPct = 0.02, [double]$PlayBottomPct = 0.82,
    [double]$CartTopPct = 0.82, [double]$CartBottomPct = 0.98
)

# Per pixel work lives in C#. PowerShell cannot loop the play area at 60 fps.
$cs = @'
using System;
using System.Text;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class QB {
    // Client rect, not window rect, so borders never count as board.
    delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] static extern bool ClientToScreen(IntPtr h, ref POINT p);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    public struct RECT { public int L,T,R,B; }
    public struct POINT { public int X,Y; }
    public static int WinX, WinY, WinW, WinH;
    public static IntPtr Hwnd = IntPtr.Zero;
    static IntPtr best; static int bestArea;
    public static bool FindDota() {
        best = IntPtr.Zero; bestArea = 0;
        EnumWindows((h,l) => {
            if (!IsWindowVisible(h)) return true;
            var t = new StringBuilder(256); GetWindowText(h,t,256);
            if (t.ToString() != "Dota 2") return true;
            RECT rc; GetClientRect(h, out rc);
            // Several windows answer to "Dota 2". The largest is the rendered one.
            int area = rc.R * rc.B;
            if (area > bestArea) { bestArea = area; best = h; }
            return true;
        }, IntPtr.Zero);
        if (best == IntPtr.Zero) return false;
        RECT c; GetClientRect(best, out c);
        POINT p; p.X = 0; p.Y = 0; ClientToScreen(best, ref p);
        WinX = p.X; WinY = p.Y; WinW = c.R; WinH = c.B; Hwnd = best;
        return true;
    }
    public static bool DotaFocused(){ return GetForegroundWindow() == Hwnd; }

    // Hardware scancodes, not virtual keys. The game ignores a plain VK event.
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vKey);
    [StructLayout(LayoutKind.Sequential)] struct INPUT { public uint type; public InputUnion U; }
    [StructLayout(LayoutKind.Explicit)] struct InputUnion {
        [FieldOffset(0)] public MOUSEINPUT mi; [FieldOffset(0)] public KEYBDINPUT ki; }
    [StructLayout(LayoutKind.Sequential)] struct MOUSEINPUT {
        public int dx; public int dy; public uint mouseData; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
    [StructLayout(LayoutKind.Sequential)] struct KEYBDINPUT {
        public ushort wVk; public ushort wScan; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
    [DllImport("user32.dll", SetLastError=true)] static extern uint SendInput(uint n, INPUT[] p, int cb);
    const uint SCAN = 0x0008, KEYUP = 0x0002;
    static void Key(ushort sc, bool up) {
        INPUT[] i = new INPUT[1];
        i[0].type = 1; i[0].U.ki.wScan = sc;
        i[0].U.ki.dwFlags = SCAN | (up ? KEYUP : 0u);
        SendInput(1, i, Marshal.SizeOf(typeof(INPUT)));
    }
    public static void Down(ushort s){ Key(s,false); }
    public static void Up(ushort s){ Key(s,true); }
    public static bool KeyPressed(int vk){ return (GetAsyncKeyState(vk) & 0x8000) != 0; }

    // Allocated once and reused. Rebuilding per frame costs more than the capture.
    static Bitmap bmp; static Graphics g; static byte[] prevGray; static int W,H;
    public static int BootX = -1, BootY = -1, CartX = -1;

    public static void Init(int w, int h){
        SetProcessDPIAware();
        bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        g = Graphics.FromImage(bmp);
        W = w; H = h; prevGray = null; BootX = w/2; CartX = w/2;
    }

    public static void Process(int left, int top, int playTop, int playBottom,
                               int cartTop, int cartBottom, int diffTh){
        g.CopyFromScreen(left, top, 0, 0, new Size(W, H), CopyPixelOperation.SourceCopy);
        BitmapData bd = bmp.LockBits(new Rectangle(0,0,W,H), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        int stride = bd.Stride;
        byte[] raw = new byte[stride * H];
        Marshal.Copy(bd.Scan0, raw, 0, raw.Length);
        bmp.UnlockBits(bd);

        // Motion only needs brightness, so one grey byte per pixel, not three.
        byte[] gray = new byte[W * H];
        for (int y = 0; y < H; y++){
            int row = y*stride, grow = y*W;
            for (int x = 0; x < W; x++){ int i = row + x*4; gray[grow+x] = (byte)((raw[i]+raw[i+1]+raw[i+2])/3); }
        }

        int edge = (int)(W*0.05);   // golden ropes are brown enough to drag the average

        // Red has to beat both other channels, which is what rejects the trim.
        long cx=0, ccnt=0;
        for (int y = cartTop; y < cartBottom; y++){
            int row = y*stride;
            for (int x = edge; x < W-edge; x++){
                int i = row + x*4;
                int b = raw[i], gr = raw[i+1], r = raw[i+2];
                if (r > 110 && gr*2 < r && b*2 < r){ cx += x; ccnt++; }
            }
        }
        if (ccnt >= 12) CartX = (int)(cx/ccnt);

        // The boot is the only thing both brown and moving. The moon moves but is
        // blue, the blocks are brown but still. First frame has nothing to compare.
        if (prevGray == null){ prevGray = gray; return; }
        long sx=0, sy=0, cnt=0;
        for (int y=playTop; y<playBottom; y++){
            int rowg=y*W, rows=y*stride;
            for (int x=edge; x<W-edge; x++){
                int gd = gray[rowg+x]-prevGray[rowg+x]; if(gd<0)gd=-gd;
                if (gd <= diffTh) continue;
                int i=rows+x*4; int b=raw[i], grn=raw[i+1], r=raw[i+2];
                if (r>90 && r>b+25 && grn>b && r<245 && grn<r){ sx+=x; sy+=y; cnt++; }
            }
        }
        // Average of every match, so a stray pixel barely moves it. -1 means no boot.
        if (cnt>=15){ BootX=(int)(sx/cnt); BootY=(int)(sy/cnt); } else { BootX=-1; BootY=-1; }
        prevGray = gray;
    }
}
'@
Add-Type -TypeDefinition $cs -ReferencedAssemblies System.Drawing | Out-Null

$VK_END = 0x23
$SC_A = 0x1E; $SC_D = 0x20; $SC_SPACE = 0x39

# Redrawing in place needs a real console. Piped output throws on the cursor.
$UseConsole = $true
try { [void][Console]::CursorTop } catch { $UseConsole = $false }

function Write-Header($ww,$wh,$aw,$ah,$ax,$ay) {
    try { Clear-Host } catch {}
    Write-Host ""
    Write-Host "  ==================================================" -ForegroundColor Cyan
    Write-Host "            BOOT BREAKER BOT   Dota 2 Carnival"       -ForegroundColor Cyan
    Write-Host "  ==================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host ("   Dota window : {0} x {1}" -f $ww,$wh) -ForegroundColor DarkGray
    Write-Host ("   Play area   : {0} x {1}  at ({2}, {3})" -f $aw,$ah,$ax,$ay) -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "   The bot launches the boot and keeps the cart under it." -ForegroundColor Gray
    Write-Host "   It only acts while Dota is focused. Press END to stop." -ForegroundColor Gray
    Write-Host ""
    Write-Host "  ==================================================" -ForegroundColor DarkGray
}

if (-not [QB]::FindDota()) {
    Write-Host "Dota 2 window not found. Open the game and try again." -ForegroundColor Red
    Start-Sleep -Seconds 3; return
}
$wx=[QB]::WinX; $wy=[QB]::WinY; $ww=[QB]::WinW; $wh=[QB]::WinH

# Width comes from the window height and is centered, so any resolution fits.
$Width  = [int]($wh * $BoardWByH)
$Height = [int]($wh * $BoardHByH)
$Left   = $wx + [int]($ww/2) - [int]($Width/2)
$Top    = $wy + [int]($wh * $BoardTopF)
$PlayTop=[int]($Height*$PlayTopPct); $playBottom=[int]($Height*$PlayBottomPct)
$cartTop=[int]($Height*$CartTopPct); $cartBottom=[int]($Height*$CartBottomPct)

Write-Header $ww $wh $Width $Height $Left $Top
$statusRow = 0
if ($UseConsole) { $statusRow = [Console]::CursorTop }
Write-Host "   Status :" -ForegroundColor Gray
Write-Host "   Boot   :" -ForegroundColor Gray
Write-Host "   Cart   :" -ForegroundColor Gray
Write-Host "   Loop   :" -ForegroundColor Gray
Write-Host "  ==================================================" -ForegroundColor DarkGray
Write-Host ""
Write-Host "   Starting in 3s. Focus Dota and get ready." -ForegroundColor Yellow
Start-Sleep -Seconds 3

# Rewrites one line where it is, instead of scrolling a new block every frame.
function Set-Line($offset,$label,$value,$color) {
    if (-not $UseConsole) { return }
    try {
        [Console]::SetCursorPosition(0, $statusRow + $offset)
        $line = ("   {0}: {1}" -f $label, $value).PadRight(52)
        Write-Host $line -ForegroundColor $color
    } catch { }
}

[QB]::Init($Width, $Height)
$held=0
$lost=99
$frameMs=[int](1000/$Fps)
$sw=[System.Diagnostics.Stopwatch]::new()

$fps=0; $fcount=0; $fclock=[System.Diagnostics.Stopwatch]::StartNew()
$uiClock=[System.Diagnostics.Stopwatch]::StartNew()

try {
    while (-not [QB]::KeyPressed($VK_END)) {
        $sw.Restart()

        # Alt tabbing parks the bot instead of typing into whatever is focused.
        if (-not [QB]::DotaFocused()) {
            if ($held -ne 0) { [QB]::Up([uint16]$held); $held=0 }
            Set-Line 0 "Status" "( ) OUT OF FOCUS, click the Dota window" 'DarkYellow'
            Start-Sleep -Milliseconds 120
            continue
        }

        [QB]::Process($Left,$Top,$PlayTop,$playBottom,$cartTop,$cartBottom,$DiffThreshold)
        $boot=[QB]::BootX; $booty=[QB]::BootY; $cart=[QB]::CartX

        if ($boot -ge 0) {
            # Follow, never predict. The cart outruns the boot, so chasing cannot be wrong.
            $lost=0; $state='tracking'
            if ($cart -ge 0) {
                $err = $boot - $cart; $want=0
                if     ($err -gt  $DeadZone) { $want=$SC_D }
                elseif ($err -lt -$DeadZone) { $want=$SC_A }
                # Held down, not tapped. Re-pressing every frame stutters the cart.
                if ($want -ne $held) {
                    if ($held -ne 0) { [QB]::Up([uint16]$held) }
                    if ($want -ne 0) { [QB]::Down([uint16]$want) }
                    $held=$want
                }
            }
        } else {
            # Spaced out, and only after a few blank frames, so one bad read does not spam space.
            $lost++; $state='launching'
            if ($held -ne 0) { [QB]::Up([uint16]$held); $held=0 }
            if ($lost -gt 5 -and $lost % 10 -eq 0) {
                [QB]::Down($SC_SPACE); Start-Sleep -Milliseconds 40; [QB]::Up($SC_SPACE)
            }
        }

        $fcount++
        if ($fclock.ElapsedMilliseconds -ge 1000) { $fps=$fcount; $fcount=0; $fclock.Restart() }

        # A console write costs more than a frame, so ten updates a second, not sixty.
        if ($uiClock.ElapsedMilliseconds -ge 100) {
            $uiClock.Restart()
            $dir = if ($held -eq $SC_A){'<< LEFT '} elseif ($held -eq $SC_D){'RIGHT >>'} else {'  hold  '}
            switch ($state) {
                'tracking'  { Set-Line 0 "Status" "(*) TRACKING boot"        'Green' }
                'launching' { Set-Line 0 "Status" "(>) LAUNCHING boot"       'Yellow' }
                default     { Set-Line 0 "Status" "(.) waiting for boot..."  'DarkCyan' }
            }
            if ($boot -ge 0) {
                Set-Line 1 "Boot  " ("x={0,-4}  y={1,-4}  {2}" -f $boot,$booty,$dir) 'White'
            } else {
                Set-Line 1 "Boot  " "not in play" 'DarkGray'
            }
            Set-Line 2 "Cart  " ("x={0}" -f $cart) 'White'
            Set-Line 3 "Loop  " ("{0} fps" -f $fps) 'DarkGray'
        }

        $rest=$frameMs-[int]$sw.ElapsedMilliseconds
        if ($rest -gt 1) { Start-Sleep -Milliseconds $rest }
    }
} finally {
    # A key left down keeps the cart sliding after the bot is gone.
    if ($held -ne 0) { [QB]::Up([uint16]$held) }
    if ($UseConsole) { try { [Console]::SetCursorPosition(0, $statusRow + 6) } catch {} }
    Write-Host ""
    Write-Host "   Bot stopped. Keys released." -ForegroundColor Cyan
}
