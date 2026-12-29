# Skillurile și regulile mele globale de Claude Code

O copie a ceea ce am în `~/.claude` (pe calculatorul ăsta, `C:\Users\User\.claude`), ca să am istoricul modificărilor și ca să nu pierd nimic când schimb calculatorul.

| Aici | În `~/.claude` | Ce este |
|---|---|---|
| `global-CLAUDE.md` | `CLAUDE.md` | regulile globale, încărcate în orice sesiune |
| `rules/`, dacă apare | `rules/` | reguli globale în fișiere separate |
| `skills/` | `skills/` | comenzile `/` făcute de mine |
| `scripts/` | `scripts/` | scripturile pe care le folosesc regulile, skillurile și hookurile |

## Cum rămâne la zi

- **Modific doar originalele, din `~/.claude`.** Copierea merge într-un singur sens: ce schimb aici se pierde la următoarea copiere, în afară de acest README. Un skill șters din `~/.claude` dispare și de aici, dar rămâne în istoricul Git.
- Copierea o face `scripts/sync-claude-skills.ps1`, pornit de hookurile din `~/.claude/settings.json`: imediat după ce Claude modifică un fișier din `~/.claude` și la începutul fiecărei sesiuni, pentru ce s-a schimbat altfel (de mână sau din terminal).
- **Commitul și push-ul rămân la mine.** Hookul doar aduce fișierele aici și îi spune lui Claude ce s-a schimbat, ca să mă anunțe. Până la push, o modificare există doar pe calculatorul ăsta.
- Hookurile stau pe un singur calculator: de pe două, fiecare ar pune aici versiunea lui.

Copiere pe loc, fără să aștept hookul:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.claude\scripts\sync-claude-skills.ps1" -Target D:\Tudor\CSharpCode\AIUtils\Claude-Skills
```

## Ce nu e aici

- `skills/synced/`: skillurile de la Anthropic. Claude Code le descarcă singur din contul meu claude.ai.
- `settings.json`: poate ajunge să conțină chei. Hookurile din el sunt mai jos.
- Memoria, planurile și conversațiile din `~/.claude`.

## Pe un calculator nou

Întâi fișierele, apoi hookurile.

1. Clonez repo-ul și, în PowerShell, din folderul în care e acest README, pun fișierele la locul lor:

   ```powershell
   $dst = "$env:USERPROFILE\.claude"
   New-Item -ItemType Directory -Force $dst | Out-Null
   Get-ChildItem -Directory | Copy-Item -Destination $dst -Recurse -Force
   Copy-Item -Force global-CLAUDE.md "$dst\CLAUDE.md"
   ```

2. Dacă numele de utilizator e altul, înlocuiesc `C:\Users\User` în `~/.claude/CLAUDE.md` și în ce copiez la pașii 3 și 4.
3. Adaug hookurile în `~/.claude/settings.json`, lângă ce e deja acolo, cu numele de utilizator și calea repo-ului de pe calculatorul nou:

   ```json
   "hooks": {
     "PostToolUse": [
       {
         "matcher": "Edit|Write",
         "hooks": [
           {
             "type": "command",
             "if": "Edit(~/.claude/**)",
             "command": "powershell.exe",
             "args": ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", "C:/Users/User/.claude/scripts/sync-claude-skills.ps1", "-Target", "D:/Tudor/CSharpCode/AIUtils/Claude-Skills", "-Hook"],
             "timeout": 60
           },
           {
             "type": "command",
             "if": "Write(~/.claude/**)",
             "command": "powershell.exe",
             "args": ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", "C:/Users/User/.claude/scripts/sync-claude-skills.ps1", "-Target", "D:/Tudor/CSharpCode/AIUtils/Claude-Skills", "-Hook"],
             "timeout": 60
           }
         ]
       }
     ],
     "SessionStart": [
       {
         "hooks": [
           {
             "type": "command",
             "command": "powershell.exe",
             "args": ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", "C:/Users/User/.claude/scripts/sync-claude-skills.ps1", "-Target", "D:/Tudor/CSharpCode/AIUtils/Claude-Skills", "-Hook"],
             "async": true,
             "timeout": 60
           }
         ]
       }
     ]
   }
   ```

4. Pornesc și curățarea worktree-urilor, cu cele două comenzi `git config` de sub `.NOTES` din `scripts/clean-worktrees.ps1`.
5. Verific: deschid o sesiune nouă, iar `git status` nu trebuie să arate nimic schimbat aici, în afară de numele de la pasul 2.

Ca să opresc sincronizarea, șterg cele trei hookuri din `settings.json`.
