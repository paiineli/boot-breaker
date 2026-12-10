<#
  Boot Breaker Bot: joga o minigame Quebra-Botas do Dark Carnival no Dota 2.
  Rode Start-BootBreaker.bat como administrador. END para parar.
#>

param(
    [int]$ZonaMorta       = 14,   # quão colado na bota o carrinho fica
    [int]$LimiarDiferenca = 26,   # quão fácil a bota é detectada
    [int]$Fps             = 60,   # deixe igual ao fps_max do Dota

    # Proporções da área de jogo derivadas da ALTURA da janela, para servir em qualquer resolução.
    [double]$TabuleiroLarguraPorAltura = 0.614,
    [double]$TabuleiroTopoPct          = 0.160,
    [double]$TabuleiroAlturaPorAltura  = 0.765,
    [double]$JogoTopoPct = 0.02, [double]$JogoBasePct = 0.82,
    [double]$CarrinhoTopoPct = 0.82, [double]$CarrinhoBasePct = 0.98
)

# O trabalho por pixel fica em C#: o PowerShell não varre a área de jogo a 60 fps.
$codigoCs = @'
using System;
using System.Text;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class BotQuebraBotas {
    // Área cliente, não a janela inteira, para a borda nunca contar como tabuleiro.
    delegate bool CallbackJanela(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(CallbackJanela cb, IntPtr l);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] static extern bool ClientToScreen(IntPtr h, ref POINT p);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    public struct RECT { public int L,T,R,B; }
    public struct POINT { public int X,Y; }
    public static int JanelaX, JanelaY, JanelaLargura, JanelaAltura;
    public static IntPtr Hwnd = IntPtr.Zero;
    static IntPtr melhor; static int melhorArea;
    public static bool EncontrarDota() {
        melhor = IntPtr.Zero; melhorArea = 0;
        EnumWindows((h,l) => {
            if (!IsWindowVisible(h)) return true;
            var titulo = new StringBuilder(256); GetWindowText(h,titulo,256);
            if (titulo.ToString() != "Dota 2") return true;
            RECT rc; GetClientRect(h, out rc);
            // Várias janelas se chamam "Dota 2". A maior é a renderizada.
            int area = rc.R * rc.B;
            if (area > melhorArea) { melhorArea = area; melhor = h; }
            return true;
        }, IntPtr.Zero);
        if (melhor == IntPtr.Zero) return false;
        RECT c; GetClientRect(melhor, out c);
        POINT p; p.X = 0; p.Y = 0; ClientToScreen(melhor, ref p);
        JanelaX = p.X; JanelaY = p.Y; JanelaLargura = c.R; JanelaAltura = c.B; Hwnd = melhor;
        return true;
    }
    public static bool DotaEmFoco(){ return GetForegroundWindow() == Hwnd; }

    // Scancodes de hardware, não virtual keys. O jogo ignora um evento VK puro.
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
    const uint FlagScancode = 0x0008, FlagSoltar = 0x0002;
    static void EnviarTecla(ushort scancode, bool soltar) {
        INPUT[] entrada = new INPUT[1];
        entrada[0].type = 1; entrada[0].U.ki.wScan = scancode;
        entrada[0].U.ki.dwFlags = FlagScancode | (soltar ? FlagSoltar : 0u);
        SendInput(1, entrada, Marshal.SizeOf(typeof(INPUT)));
    }
    public static void Pressionar(ushort s){ EnviarTecla(s,false); }
    public static void Soltar(ushort s){ EnviarTecla(s,true); }
    public static bool TeclaPressionada(int vk){ return (GetAsyncKeyState(vk) & 0x8000) != 0; }

    // Alocados uma vez e reaproveitados. Recriar a cada quadro custa mais que a captura.
    static Bitmap imagem; static Graphics grafico; static byte[] cinzaAnterior; static int largura, altura;
    public static int BotaX = -1, BotaY = -1, CarrinhoX = -1;

    public static void Iniciar(int l, int a){
        SetProcessDPIAware();
        imagem = new Bitmap(l, a, PixelFormat.Format32bppArgb);
        grafico = Graphics.FromImage(imagem);
        largura = l; altura = a; cinzaAnterior = null; BotaX = l/2; CarrinhoX = l/2;
    }

    public static void Processar(int esquerda, int topo, int jogoTopo, int jogoBase,
                                 int carrinhoTopo, int carrinhoBase, int limiarDiferenca){
        grafico.CopyFromScreen(esquerda, topo, 0, 0, new Size(largura, altura), CopyPixelOperation.SourceCopy);
        BitmapData dados = imagem.LockBits(new Rectangle(0,0,largura,altura), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        int stride = dados.Stride;
        byte[] bruto = new byte[stride * altura];
        Marshal.Copy(dados.Scan0, bruto, 0, bruto.Length);
        imagem.UnlockBits(dados);

        // Movimento só precisa de brilho: um byte cinza por pixel, não três.
        byte[] cinza = new byte[largura * altura];
        for (int y = 0; y < altura; y++){
            int linha = y*stride, linhaCinza = y*largura;
            for (int x = 0; x < largura; x++){ int i = linha + x*4; cinza[linhaCinza+x] = (byte)((bruto[i]+bruto[i+1]+bruto[i+2])/3); }
        }

        int borda = (int)(largura*0.05);   // as cordas douradas são marrons o bastante para puxar a média

        // O vermelho precisa vencer os outros dois canais, o que descarta o acabamento.
        long somaCarrinhoX=0, contagemCarrinho=0;
        for (int y = carrinhoTopo; y < carrinhoBase; y++){
            int linha = y*stride;
            for (int x = borda; x < largura-borda; x++){
                int i = linha + x*4;
                int b = bruto[i], g = bruto[i+1], r = bruto[i+2];
                if (r > 110 && g*2 < r && b*2 < r){ somaCarrinhoX += x; contagemCarrinho++; }
            }
        }
        if (contagemCarrinho >= 12) CarrinhoX = (int)(somaCarrinhoX/contagemCarrinho);

        // A bota é a única coisa marrom e em movimento. A lua se move mas é azul, os blocos
        // são marrons mas parados. O primeiro quadro não tem com o que comparar.
        if (cinzaAnterior == null){ cinzaAnterior = cinza; return; }
        long somaX=0, somaY=0, contagem=0;
        for (int y=jogoTopo; y<jogoBase; y++){
            int linhaCinza=y*largura, linha=y*stride;
            for (int x=borda; x<largura-borda; x++){
                int diferenca = cinza[linhaCinza+x]-cinzaAnterior[linhaCinza+x]; if(diferenca<0)diferenca=-diferenca;
                if (diferenca <= limiarDiferenca) continue;
                int i=linha+x*4; int b=bruto[i], g=bruto[i+1], r=bruto[i+2];
                if (r>90 && r>b+25 && g>b && r<245 && g<r){ somaX+=x; somaY+=y; contagem++; }
            }
        }
        // Média de todos os acertos, para um pixel solto quase não mexer o alvo. -1 é sem bota.
        if (contagem>=15){ BotaX=(int)(somaX/contagem); BotaY=(int)(somaY/contagem); } else { BotaX=-1; BotaY=-1; }
        cinzaAnterior = cinza;
    }
}
'@
Add-Type -TypeDefinition $codigoCs -ReferencedAssemblies System.Drawing | Out-Null

$VkEnd = 0x23
$ScA = 0x1E; $ScD = 0x20; $ScEspaco = 0x39

# Redesenhar no lugar exige um console de verdade. Saída redirecionada estoura no cursor.
$usarConsole = $true
try { [void][Console]::CursorTop } catch { $usarConsole = $false }

function Write-Cabecalho($JanelaLargura, $JanelaAltura, $AreaLargura, $AreaAltura, $AreaX, $AreaY) {
    try { Clear-Host } catch {}
    Write-Host ""
    Write-Host "  ==================================================" -ForegroundColor Cyan
    Write-Host "            BOOT BREAKER BOT   Dota 2 Carnival"       -ForegroundColor Cyan
    Write-Host "  ==================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host ("   Janela do Dota : {0} x {1}" -f $JanelaLargura, $JanelaAltura) -ForegroundColor DarkGray
    Write-Host ("   Área de jogo   : {0} x {1}  em ({2}, {3})" -f $AreaLargura, $AreaAltura, $AreaX, $AreaY) -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "   O bot lança a bota e mantém o carrinho embaixo dela." -ForegroundColor Gray
    Write-Host "   Só age com o Dota em foco. Aperte END para parar." -ForegroundColor Gray
    Write-Host ""
    Write-Host "  ==================================================" -ForegroundColor DarkGray
}

if (-not [BotQuebraBotas]::EncontrarDota()) {
    Write-Host "Janela do Dota 2 não encontrada. Abra o jogo e tente de novo." -ForegroundColor Red
    Start-Sleep -Seconds 3; return
}
$janelaX = [BotQuebraBotas]::JanelaX; $janelaY = [BotQuebraBotas]::JanelaY
$janelaLargura = [BotQuebraBotas]::JanelaLargura; $janelaAltura = [BotQuebraBotas]::JanelaAltura

$largura  = [int]($janelaAltura * $TabuleiroLarguraPorAltura)
$altura   = [int]($janelaAltura * $TabuleiroAlturaPorAltura)
$esquerda = $janelaX + [int]($janelaLargura / 2) - [int]($largura / 2)
$topo     = $janelaY + [int]($janelaAltura * $TabuleiroTopoPct)
$jogoTopo = [int]($altura * $JogoTopoPct); $jogoBase = [int]($altura * $JogoBasePct)
$carrinhoTopo = [int]($altura * $CarrinhoTopoPct); $carrinhoBase = [int]($altura * $CarrinhoBasePct)

Write-Cabecalho $janelaLargura $janelaAltura $largura $altura $esquerda $topo
$linhaStatus = 0
if ($usarConsole) { $linhaStatus = [Console]::CursorTop }
Write-Host "   Status  :" -ForegroundColor Gray
Write-Host "   Bota    :" -ForegroundColor Gray
Write-Host "   Carrinho:" -ForegroundColor Gray
Write-Host "   Loop    :" -ForegroundColor Gray
Write-Host "  ==================================================" -ForegroundColor DarkGray
Write-Host ""
Write-Host "   Começando em 3s. Coloque o Dota em foco." -ForegroundColor Yellow
Start-Sleep -Seconds 3

# Reescreve uma linha no lugar em vez de rolar um bloco novo a cada quadro.
function Set-Linha($Deslocamento, $Rotulo, $Valor, $Cor) {
    if (-not $usarConsole) { return }
    try {
        [Console]::SetCursorPosition(0, $linhaStatus + $Deslocamento)
        $texto = ("   {0}: {1}" -f $Rotulo, $Valor).PadRight(52)
        Write-Host $texto -ForegroundColor $Cor
    } catch { }
}

[BotQuebraBotas]::Iniciar($largura, $altura)
$teclaSegurada = 0
$quadrosSemBota = 99
$msPorQuadro = [int](1000 / $Fps)
$cronometroQuadro = [System.Diagnostics.Stopwatch]::new()

$fpsMedido = 0; $contagemQuadros = 0; $cronometroFps = [System.Diagnostics.Stopwatch]::StartNew()
$cronometroTela = [System.Diagnostics.Stopwatch]::StartNew()

try {
    while (-not [BotQuebraBotas]::TeclaPressionada($VkEnd)) {
        $cronometroQuadro.Restart()

        # Dar alt tab estaciona o bot em vez de digitar no que estiver em foco.
        if (-not [BotQuebraBotas]::DotaEmFoco()) {
            if ($teclaSegurada -ne 0) { [BotQuebraBotas]::Soltar([uint16]$teclaSegurada); $teclaSegurada = 0 }
            Set-Linha 0 "Status  " "( ) FORA DE FOCO, clique na janela do Dota" 'DarkYellow'
            Start-Sleep -Milliseconds 120
            continue
        }

        [BotQuebraBotas]::Processar($esquerda, $topo, $jogoTopo, $jogoBase, $carrinhoTopo, $carrinhoBase, $LimiarDiferenca)
        $botaX = [BotQuebraBotas]::BotaX; $botaY = [BotQuebraBotas]::BotaY; $carrinhoX = [BotQuebraBotas]::CarrinhoX

        if ($botaX -ge 0) {
            # Seguir, nunca prever. O carrinho é mais rápido que a bota, então perseguir não erra.
            $quadrosSemBota = 0; $estado = 'rastreando'
            if ($carrinhoX -ge 0) {
                $erro = $botaX - $carrinhoX; $teclaDesejada = 0
                if     ($erro -gt  $ZonaMorta) { $teclaDesejada = $ScD }
                elseif ($erro -lt -$ZonaMorta) { $teclaDesejada = $ScA }
                # Segurada, não tocada. Apertar de novo a cada quadro faz o carrinho engasgar.
                if ($teclaDesejada -ne $teclaSegurada) {
                    if ($teclaSegurada -ne 0) { [BotQuebraBotas]::Soltar([uint16]$teclaSegurada) }
                    if ($teclaDesejada -ne 0) { [BotQuebraBotas]::Pressionar([uint16]$teclaDesejada) }
                    $teclaSegurada = $teclaDesejada
                }
            }
        } else {
            # Espaçado, e só depois de alguns quadros vazios, para uma leitura ruim não metralhar o espaço.
            $quadrosSemBota++; $estado = 'lancando'
            if ($teclaSegurada -ne 0) { [BotQuebraBotas]::Soltar([uint16]$teclaSegurada); $teclaSegurada = 0 }
            if ($quadrosSemBota -gt 5 -and $quadrosSemBota % 10 -eq 0) {
                [BotQuebraBotas]::Pressionar($ScEspaco); Start-Sleep -Milliseconds 40; [BotQuebraBotas]::Soltar($ScEspaco)
            }
        }

        $contagemQuadros++
        if ($cronometroFps.ElapsedMilliseconds -ge 1000) { $fpsMedido = $contagemQuadros; $contagemQuadros = 0; $cronometroFps.Restart() }

        # Escrever no console custa mais que um quadro, então dez atualizações por segundo, não sessenta.
        if ($cronometroTela.ElapsedMilliseconds -ge 100) {
            $cronometroTela.Restart()
            $direcao = if ($teclaSegurada -eq $ScA) { '<< ESQ  ' } elseif ($teclaSegurada -eq $ScD) { ' DIR >> ' } else { ' parado ' }
            switch ($estado) {
                'rastreando' { Set-Linha 0 "Status  " "(*) RASTREANDO a bota" 'Green' }
                'lancando'   { Set-Linha 0 "Status  " "(>) LANÇANDO a bota"   'Yellow' }
            }
            if ($botaX -ge 0) {
                Set-Linha 1 "Bota    " ("x={0,-4}  y={1,-4}  {2}" -f $botaX, $botaY, $direcao) 'White'
            } else {
                Set-Linha 1 "Bota    " "fora de jogo" 'DarkGray'
            }
            Set-Linha 2 "Carrinho" ("x={0}" -f $carrinhoX) 'White'
            Set-Linha 3 "Loop    " ("{0} fps" -f $fpsMedido) 'DarkGray'
        }

        $restante = $msPorQuadro - [int]$cronometroQuadro.ElapsedMilliseconds
        if ($restante -gt 1) { Start-Sleep -Milliseconds $restante }
    }
} finally {
    # Uma tecla esquecida apertada deixa o carrinho deslizando depois que o bot sai.
    if ($teclaSegurada -ne 0) { [BotQuebraBotas]::Soltar([uint16]$teclaSegurada) }
    if ($usarConsole) { try { [Console]::SetCursorPosition(0, $linhaStatus + 6) } catch {} }
    Write-Host ""
    Write-Host "   Bot parado. Teclas liberadas." -ForegroundColor Cyan
}
