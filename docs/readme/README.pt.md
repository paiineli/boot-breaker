<h1 align="center">
  <img src="../../docs/assets/icon.svg" alt="Boot Breaker" width="64" valign="middle" /> Boot Breaker
</h1>

<p align="center">
  <img src="https://img.shields.io/badge/PowerShell-08C?style=flat&logo=powershell&logoColor=white" alt="PowerShell" />
  <img src="https://img.shields.io/badge/C%23-08C?style=flat&logo=dotnet&logoColor=white" alt="C#" />
  <img src="https://img.shields.io/badge/Windows-4493F8?style=flat-square" alt="Plataforma: Windows" />
  <img src="https://img.shields.io/badge/Dota%202-Dark%20Carnival-4493F8?style=flat-square" alt="Jogo: Dota 2 Dark Carnival" />
</p>

<p align="center">
  <sub><a href="../../README.md">English</a> · Português</sub>
</p>

<h2 align="center">Aonde a bota vai, o carrinho vai atrás.</h2>

<p align="center">
  O Boot Breaker joga por você o Quebra-Botas, minigame do Dark Carnival no Dota 2.
  Ele lê o tabuleiro direto da tela, lança a bota e mantém o carrinho embaixo dela.
  Um arquivo PowerShell, nada para instalar, nenhum arquivo do jogo tocado.
</p>

<h3 align="center"><a href="https://www.youtube.com/watch?v=K_b3HQdfmjw"><ins>Veja jogando</ins></a> &nbsp;·&nbsp; <a href="#como-come%C3%A7ar"><ins>Como começar →</ins></a></h3>

<p align="center">
  <img src="../../docs/assets/readme-hero.gif" alt="O bot movendo o carrinho vermelho para a esquerda e para a direita para mantê-lo embaixo da bota enquanto os blocos quebram" width="520" />
</p>

## Funcionalidades

<table>
<tr>
<td width="50%" valign="middle">

### Três coisas marrons, uma bota só

Os blocos são marrons, mas ficam parados. A lua se move, mas é azul. Um pixel só conta se for marrom *e* tiver mudado desde o último quadro, e aí sobra só a bota no tabuleiro.

</td>
<td width="50%">

<!-- TODO: capturar um quadro com os pixels detectados como bota destacados sobre o tabuleiro -->
<img src="../../docs/assets/readme-features/deteccao.png" alt="Tabuleiro com os pixels detectados como bota destacados, blocos e lua ignorados" />

</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Segue, nunca adivinha

A cada quadro ele compara o x da bota com o do carrinho e segura `A` ou `D` até a distância fechar. O carrinho é mais rápido que a bota, então perseguir não tem como errar o palpite.

</td>
<td width="50%">

<!-- TODO: capturar o painel de status do console rastreando (Status, Bota, Carrinho, Loop) -->
<img src="../../docs/assets/readme-features/perseguicao.png" alt="Painel do console mostrando o bot rastreando a bota com x, y e a direção segurada" />

</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Qualquer resolução, zero calibração

Toda medida é uma proporção da janela do jogo, não um pixel fixo. Janela, tela cheia, 1080p ou 4K: o mesmo arquivo, sem etapa de configuração.

</td>
<td width="50%">

<!-- TODO: capturar o jogo numa janela pequena com o bot rodando, lado a lado com a tela cheia -->
<img src="../../docs/assets/readme-features/resolucao.png" alt="O jogo rodando numa janela pequena e em tela cheia com o bot rastreando nos dois" />

</td>
</tr>
</table>

**Também vem junto:**

- **Mãos fora no alt tab**: só age com o Dota em foco, então nada é digitado nas suas outras janelas.
- **Lança sozinho**: sem bota em jogo, ele aperta espaço até aparecer uma.
- **Saída limpa**: aperte `END` e toda tecla segurada é solta.
- **Sem rastro**: lê a tela e envia teclas. Não se anexa ao processo, não lê memória, não mexe em arquivo do jogo. Apagar a pasta é a desinstalação inteira.

---

## Feito com

<kbd><img src="https://cdn.simpleicons.org/powershell" width="16" valign="middle" /> PowerShell</kbd>&nbsp;
<kbd><img src="https://cdn.simpleicons.org/dotnet" width="16" valign="middle" /> C#</kbd>&nbsp;
<kbd>System.Drawing</kbd>&nbsp;
<kbd>WinAPI · BitBlt · SendInput</kbd>

## Como começar

Você precisa de Windows e Dota 2. O Windows PowerShell 5.1 já vem no Windows, então não há mais nada para instalar.

1. No Dota, associe uma tecla ao console em Teclas de Atalho e ative o console em Opções Avançadas.
2. Abra o console e trave o frame rate para os quadros ficarem estáveis o bastante para leitura:

   ```
   fps_max 60
   ```

3. [Baixe o zip](https://github.com/paiineli/boot-breaker/archive/refs/heads/main.zip) e extraia onde quiser.
4. Clique com o botão direito em `Start-BootBreaker.bat` e execute como administrador.
5. Abra o minigame Quebra-Botas, aperte jogar e solte o controle. Aperte `END` para parar.

### Ajuste fino

Rode o script direto para passar opções:

```powershell
powershell -ExecutionPolicy Bypass -File .\Start-BootBreaker.ps1 -ZonaMorta 10
```

| Opção | Padrão | Efeito |
|---|---|---|
| `-ZonaMorta` | `14` | Quão colado na bota o carrinho fica. Menor é mais colado. |
| `-LimiarDiferenca` | `26` | Quão fácil a bota é detectada. Menor detecta com mais facilidade. |
| `-Fps` | `60` | Ritmo do loop. Deixe igual ao `fps_max`. |

## Desenvolvimento

```
Start-BootBreaker.ps1   o bot: busca da janela, leitor de pixels em C#, loop de controle
Start-BootBreaker.bat   atalho de duplo clique
docs/                   imagens e tradução do README
```

Não há build. A classe C# é compilada pelo `Add-Type` na inicialização; com o jogo fechado, o script sai com "Janela do Dota 2 não encontrada", o que serve de checagem rápida de que ainda compila.
