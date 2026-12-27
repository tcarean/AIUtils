---
name: secrete
description: Caută parole, chei și tokenuri în fiecare commit al branchului meu și în ce nu e comis încă, înainte de push. Doar citește și raportează fișierul, linia, commitul și dacă a ajuns pe server, fără să afișeze valorile. Se folosește doar când utilizatorul rulează explicit /secrete.
argument-hint: "[baza=<branch>] · Haiku, medium"
disable-model-invocation: true
---

O parolă adăugată într-un commit și ștearsă în altul nu apare în diferența finală, dar rămâne în istoric și ajunge pe server la push. De aceea căutarea ia fiecare commit al branchului meu, apoi ce nu e comis încă.

- Doar citești și raportezi. Nu modifici fișiere, nu comiți, nu faci push și nu rescrii istoricul, nici când reparația pare evidentă. Eu hotărăsc cum schimb valoarea și cum curăț istoricul.
- Valoarea nu trebuie să ajungă nici la tine: tot ce afișează o comandă rămâne în jurnalul sesiunii. Căutarea de la pasul 2 arată doar numele și locul. Nu deschide fișierele găsite și nu le afișa conținutul, nici din istoric.

## 1. Baza

```powershell
"branch: $(git branch --show-current)"; git branch -a --list 'origin/develop' 'origin/main' 'origin/master' 'develop' 'main' 'master' --format='%(refname:short) %(objectname:short) %(ahead-behind:HEAD)'
```

Fiecare rând de după `branch:` e o bază posibilă: numele, hash-ul și două numere. Al doilea număr spune câte commituri are branchul meu peste ea.

- Dacă am scris `baza=<nume>` după comandă, în listă pui doar `'origin/<nume>' '<nume>'` și o iei pe cea de pe `origin` sau, dacă nu e acolo, pe cea locală. Dacă nu apare niciuna, baza nu există: spune-mi și oprește-te. Nu căuta și nu alege alta în locul meu.
- Altfel o iei, dintre cele de pe `origin`, pe cea cu al doilea număr cel mai mic; la egalitate, pe prima. Dacă pe `origin` nu e niciuna, la fel dintre cele locale, fără branchul curent. Dacă nu rămâne niciuna, întreabă-mă.

## 2. Căutarea

Rulează comanda asta exact cum e scrisă, cu hash-ul bazei în loc de `<B>`. Nu o împărți și nu o rescrie cu variabile sau cu alte comenzi: VS Code mi-ar cere aprobare.

```powershell
foreach ($b in '<B>') { foreach ($t in (Get-Content "$env:USERPROFILE/.copilot/skills/secrete/tipare.txt") -notmatch '^#' -join '') { foreach ($g in ,@('--no-color', '--no-ext-diff', '--no-relative', '--unified=0', '-i', ("-G$t" -replace '\?='))) {
foreach ($u in ,@(git log --format=%h "$b..HEAD" --not --remotes)) { foreach ($n in ,@(git status --porcelain -uall)) { foreach ($a in ,@(git log --no-renames --numstat --format='==> %h %cs%n%B' "$b..HEAD")) {
  foreach ($c in @(
      $a
      git log -c -p $g --format='==> %h %cs' "$b..HEAD"
      '==> HEAD'; git diff --no-renames --numstat "$b...HEAD"
      '==> HEAD'; git diff $g "$b...HEAD"
      '==> stage'; git diff --cached $g
      '==> disc'; git diff $g
      '==> necomis'; $n; git diff HEAD --numstat | Select-String '^-'; (git ls-files --others --exclude-standard --full-name --eol ':/' | Select-String 'w/-text') -replace '^.*\t', "-`t-`t"
      '==> control'; '+++ b/control'; '@@ +1 @@'; '+Password=%CONTROL%'
    ) -join "`n" -split '(?m)^==> ' -ne '') {
    foreach ($s in "$(($c -split '\n')[0]) $(if ($c -match '^\w+ 2') { if ($u -contains ($c -split ' ')[0]) { 'local' } else { 'PE SERVER' } }) |") {
      if ($c -notmatch '(?m)^\+\+\+ ') {
        if ($c -split '\n' -match $t) { "$s mesajul commitului" }
        ($c -split '\n' | Select-String '^-\t|\.(pfx|p12|pem|key|ppk|jks|keystore|snk|kdbx|publishsettings)"?$|[\t /"](\.env|\.npmrc|\.netrc|\.pgpass|id_(rsa|dsa|ecdsa|ed25519)|secrets?\.json)[^/]*$' | Select-String -NotMatch '\.(png|jpe?g|gif|ico|bmp|webp|woff2?|ttf|eot)"?$') -replace '^-\t-\t', 'binar: ' -replace '^(\d+\t\d+\t|.. )', 'nume: ' -replace '^', "$s "
      }
      foreach ($f in $c -split '(?m)^\+\+\+ ' | Select-Object -Skip 1) { foreach ($h in $f -split '(?m)^@@+ .*?\+(?=\d)' | Select-Object -Skip 1) {
        foreach ($m in $h -split '\n' -notmatch '^(-| -|\\)' | Select-String -AllMatches $t) {
          if ($m.Line -match '^\+' -and ($h -notmatch '^[\d,]+ @@@' -or $m.Line -match '^\+\+')) { "$s $(($f -split '\n')[0] -replace '^"?\w/|"?\t?$'):$([int]($h -replace '(?s)\D.*') + $m.LineNumber - 2) | $($m.Matches -join ' ')" }
        }
      } }
    }
  }
  if ($n -match '^\?\?') { (git grep --untracked --no-color --full-name -InoiP -e $t '--' ($n -match '^\?\?' -replace '^...', ':/' -replace '"' -replace '(\\\d{3}|[^ -~])+', '*')) -replace '^"?(.+?)"?:(\d+):', 'fisier nou | $1:$2 | ' }
  "Verificat: $(@($a -match '^==> ').Count) commituri ($($u.Count) doar local), $(@($a -match '^(\d+|-)\t' -replace '^\S+\s+\S+\s+' | Sort-Object -Unique).Count) fisiere; necomise: $($n.Count) fisiere"
} } } } } }
```

Dacă lipsește rândul `control` sau rândul `Verificat`, ori dacă apare o eroare (`fatal:`, `error:` sau una PowerShell), căutarea nu a mers: arată-mi eroarea și oprește-te. Nu spune că nu ai găsit nimic. Dacă rezultatul e trunchiat, spune-mi că e incomplet. Un `warning:` nu e o eroare.

## 3. Cum citești rezultatul

- `<hash> <data> local | <cale>:<linie> | <nume>`: rândul a fost adăugat sau schimbat în commitul acela, care e doar la mine. `PE SERVER` în loc de `local`: commitul a ajuns deja pe server.
- `HEAD | …`: e și în ultima versiune comisă, la linia aceea.
- `stage`, `disc`, `necomis`, `fisier nou`: nu e comis încă.
- `mesajul commitului`: e în mesaj, nu într-un fișier.
- `nume: …`: fișier care, după nume, ține chei sau parole. `binar: …`: fișier în care Git nu poate căuta.
- `control` verifică doar căutarea. Nu intră în raport.

Nu ai nevoie de alte comenzi, cu o excepție: dacă un nume din commit apare în `HEAD` la altă cale, vezi redenumirile cu `git log --diff-filter=R --name-status --format=%h '<B>..HEAD'`.

Valoarea apare după nume numai când nu e un secret: o variabilă, un loc de completat sau un cuvânt ca `changeme`. Altfel comanda a ascuns-o, adică există și pare adevărată. Asta înseamnă o problemă, nu o îndoială: nu-mi spune la fiecare că nu ai văzut-o.

**Alarmă falsă** e doar ce se vede din rând că nu e un secret:

- valoarea afișată e o variabilă sau un loc de completat, ori un cuvânt de test într-un test sau într-un exemplu. Într-o configurație reală, `admin123` e o parolă;
- numele arată că e altceva: un antet sau un câmp (`ApiKeyHeader`), o adresă (`TokenUrl`), un identificator (`UserSecretsId`).

**Restul sunt probleme.** Dacă numele e îndoielnic, e tot problemă, dar scrie că trebuie să mă uit eu la linie.

## 4. Raportul, în chat

Întâi un rând: branchul, baza (și dacă ai ales-o tu) și numerele din `Verificat`. Dacă sunt 0 commituri, spune că branchul nu are nimic peste bază și că ai verificat doar ce nu e comis.

Apoi problemele: întâi cele de pe server, apoi cele din commituri locale, apoi cele necomise. Fiecare în forma asta:

```markdown
**1. Cheie API · `src/Billing/MailClient.cs:5`** (`ApiKey`)
Apărută în `1a2b3c4`, ștearsă între timp, dar rămasă în istoric. E pe server: valoarea trebuie schimbată, curățarea istoricului nu e de ajuns.
```

- Linia e cea din `HEAD`, dacă mai e acolo, și atunci scrii că e încă în ultima versiune. Altfel, e cea din commit.
- Același nume în același fișier, chiar redenumit între timp, e o singură problemă, cu toate commiturile ei. Dacă unul dintre ele e pe server, problema e pe server.
- Ce e doar local trebuie scos din istoric înainte de push, iar ce nu e comis, înainte de commit.
- Nu scrie valoarea unei probleme, nici dacă apare în rezultat, ca `admin123`.

La sfârșit, pe scurt și fără rubrici goale:

- alarmele false, câte un rând pentru fiecare fișier, cu motivul;
- fișierele binare, ca neverificate. Un `.pfx`, `.p12` sau `.jks` e o problemă, nu un fișier neverificat;
- dacă nu e nicio problemă: „Nimic găsit”, cu câte commituri și câte fișiere ai verificat.
