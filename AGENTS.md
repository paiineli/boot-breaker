# Run

- `powershell -ExecutionPolicy Bypass -File .\Start-BootBreaker.ps1`: runs the bot (Dota 2 must be open and focused).
- Same command with Dota closed is the check: it compiles the C# and exits with "Janela do Dota 2 não encontrada". Run it once when done.

# Rules

- Code is in Brazilian Portuguese: identifiers, files, comments, logs, commits. No accents in identifiers. Only README, AGENTS.md and the GitHub About are in English.
- Avoid comments. Only when code does not describe; 1 line, why not how.
- Tests are the exception. Prove a change by running it.
- No license files.
- Naming: `Verbo-Substantivo.ps1` with approved verbs, PascalCase functions and parameters, camelCase locals, no aliases.

# Footguns

- Target is Windows PowerShell 5.1: keep `Start-BootBreaker.ps1` saved as UTF-8 with BOM or accented text breaks.
- Win32 interop structs (`INPUT`, `KEYBDINPUT`, `RECT`...) keep their Win32 names and layout; `SendInput` needs scancodes, the game ignores plain VK events.
- If Dota is open, running the script sends real keystrokes (A, D, space) to the focused game window.
- Board proportions are tuned to the minigame layout; changing them breaks detection at every resolution.
