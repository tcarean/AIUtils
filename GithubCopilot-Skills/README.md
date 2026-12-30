# Workflow GitHub Copilot: modele, effort și skills personale

Ghid personal pentru lucrul cu GitHub Copilot (VS Code, harness Copilot) cu buget limitat de AI credits.

---

## 1. Rezumat

| Fază | Cum o rulezi | Model | Effort | Sesiune |
|---|---|---|---|---|
| Harta repo-ului | `/harta [zonă]` | Sonnet | Medium | nouă |
| Analiză în profunzime | `/analiza <flux/subsistem>` | Opus | High | nouă, câte una pe subiect |
| Planificare task | `/planifica <cerință>` | Opus | High | nouă |
| Implementare | `/implementeaza <plan> branch=<nume>` | Sonnet | Medium (default) | nouă |
| Taskuri mecanice | prompt direct | Haiku | Low | nouă |
| Review AI, la orice task cu logică în el | `/review-loop` | cel care face review: Opus; Fable unde greșeala costă mult | High | cea de implementare |
| Review-ul final și testarea finală | eu, pe diff | – | – | – |
| Parole și chei uitate în commituri, înainte de push | `/secrete` | Haiku | Medium | nouă |
| Review pe PR-ul unui coleg | `/pr-review branch=<nume>` | sesiunea: Sonnet; cel care face review: Opus | Medium; High | nouă |
| Actualizare hartă | `/refresh-harta [fișier]` | Sonnet | Medium | nouă |

**Principiu:** modelul scump face părțile scurte și cu impact mare (planul și review-ul AI). Modelul ieftin face partea lungă, care consumă mulți tokeni (implementarea). Review-ul final și testarea finală le fac eu, la fiecare task; review-ul AI vine înaintea lor și nu le înlocuiește.

**Regulile de lucru ale agentului** (teste înaintea codului, commit doar pe verde, doar pe branchul ales de mine, mesaje scurte, fără AI ca autor, cod și commituri în engleză) sunt în [copilot-instructions.md](copilot-instructions.md) și se aplică în orice sesiune, și fără skill.

---

## 2. Instalare (o dată pe fiecare calculator)

Totul stă în profilul meu de Windows. În repo-uri nu ajunge nimic, deci colegii nu văd și nu primesc nimic.

### 2.1 Întâi setările VS Code

`Ctrl+Shift+P` > **Preferences: Open User Settings (JSON)**, apoi adaug:

```json
"chat.agentHost.copilot.includeCoAuthoredBy": false,
"git.addAICoAuthor": "off",
"chat.tools.terminal.autoApprove": {
    "git add": true,
    "git commit": true,
    "dotnet build": true,
    "dotnet test": true,
    "git push": false,
    "git merge": false,
    "git rebase": false,
    "git reset": false,
    "git pull": false,
    "git cherry-pick": false,
    "git revert": false,
    "git am": false,
    "/\\bcommit\\b.*\\s(-[a-z]*n[a-z]*|--no-v[a-z]*)\\b/": { "approve": false, "matchCommandLine": true }
}
```

- **Prima linie e cea mai importantă.** Implicit e `true`: Copilot îi cere agentului să pună `Co-authored-by: Copilot` în fiecare commit. Se aplică sesiunilor pornite după schimbare.
- A doua linie e pentru commiturile făcute din interfața VS Code. E deja `off` implicit, dar o scriu explicit, ca o actualizare să n-o pornească (s-a întâmplat în primăvara lui 2026).
- **Aprobările:** cu `true` comanda rulează fără să mă întrebe, cu `false` mă întreabă mereu, chiar dacă am apăsat cândva „Always allow”. Cu `false` sunt comenzile care schimbă un branch fără să treacă prin hookurile din 2.3. Ultima regulă prinde `git commit --no-verify`. În locul comenzilor `dotnet` pun build-ul și testele proiectului meu.
- Dacă am deja cheia `chat.tools.terminal.autoApprove`, adaug liniile în ea, nu o scriu a doua oară.
- `git switch` rămâne cu aprobare: apare o dată pe task și văd numele branchului. La fel `git fetch`, o dată la fiecare `/pr-review`.
- Modul de permisiuni rămâne **Manual**, cel implicit. **Allow all** sare peste întrebări ([documentația VS Code](https://code.visualstudio.com/docs/agents/run/approvals)).

### 2.2 Copierea fișierelor

| Din folderul ăsta | Unde | La ce folosește |
|---|---|---|
| `copilot-instructions.md` | `%USERPROFILE%\.copilot\` | regulile de lucru, încărcate în orice sesiune |
| `harta`, `analiza`, `planifica`, `implementeaza`, `review-loop`, `secrete`, `pr-review`, `refresh-harta` (folderele întregi) | `%USERPROFILE%\.copilot\skills\` | comenzile `/` |
| `git-hooks` (cele două fișiere din el) | `%USERPROFILE%\.copilot\git-hooks\` | verificarea commiturilor, după pasul 2.3 |

În PowerShell, din folderul în care e acest README:

```powershell
$dst = "$env:USERPROFILE\.copilot"
New-Item -ItemType Directory -Force "$dst\skills", "$dst\git-hooks" | Out-Null
Copy-Item -Recurse -Force harta, analiza, planifica, implementeaza, review-loop, secrete, pr-review, refresh-harta "$dst\skills"
Copy-Item -Force git-hooks\* "$dst\git-hooks"
Copy-Item -Force copilot-instructions.md $dst
```

- Comenzile suprascriu versiunile vechi, deci le rulez din nou după orice schimbare din folderul ăsta. Suprascriu și calea soluției, pe care o pun la loc ca în 2.3. Dacă am deja reguli proprii într-un `copilot-instructions.md` din `.copilot`, le mut întâi în cel de aici.
- Numele folderului unui skill trebuie să fie identic cu câmpul `name` din `SKILL.md`.
- Toate skill-urile au `disable-model-invocation: true`: se încarcă doar când le chem cu `/`, deci nu consumă tokeni altfel.
- Un skill nu își alege modelul. **Modelul și effortul le aleg din model picker înainte de comandă.** Hint-ul din chat (`… · Sonnet, medium`) îmi amintește ce să aleg. În tot ghidul, un nume fără versiune înseamnă cea mai nouă versiune din model picker. Excepție: `/review-loop` și `/pr-review` cer singure modelul pentru subagentul care face review.

> De ce skills și nu prompt files: prompt files rulează doar în harness-ul Local, care e deprecated și va fi scos în februarie 2027.

### 2.3 Hookurile Git, doar la mine

De la versiunea [2.54](https://github.blog/open-source/git/highlights-from-git-2-54/), Git poate ține hookuri în configurația personală (`.gitconfig`). Ea nu ajunge niciodată într-un push, deci colegii nu le au. Hookurile repo-ului rulează mai departe, pe lângă ale mele.

| Hook | Când rulează | Ce refuză |
|---|---|---|
| `guard-branch` | `pre-commit` | un commit pe `main`, `master`, `develop` sau `release/*` |
| `guard-secrets` | `pre-commit` | un commit care adaugă o parolă sau o cheie |
| `guard-language` | `pre-commit` și `commit-msg` | un comentariu nou sau un mesaj cu litere românești (`ă`, `â`, `î`, `ș`, `ț`) |
| `guard-build` | `pre-commit` | un commit când soluția nu compilează (`dotnet build`) |
| `guard-message` | `commit-msg` | un mesaj peste 140 de caractere sau care trece un AI ca autor |

**Activare**, pentru toate repo-urile dintr-un folder. În loc de `D:/work/` pun folderul meu, scris cu `/`, inclusiv la sfârșit:

```powershell
git config --global --add "includeIf.gitdir/i:D:/work/.path" "$env:USERPROFILE\.copilot\git-hooks\commit-guard.gitconfig"
```

**Calea soluției, de schimbat imediat după activare.** Implicit e `C:/src/mysolutions.sln`. Cât timp fișierul de la calea configurată nu există, orice commit e refuzat cu `solution … not found`. Deschid fișierul instalat:

```powershell
notepad "$env:USERPROFILE\.copilot\git-hooks\commit-guard.gitconfig"
```

și pun calea reală în linia `solution`:

```ini
[commit-guard]
	solution = D:/work/billing-api/src/Billing.sln
```

- **Scriu calea cu `/`, nu cu `\`.** Cu `\`, de obicei orice comandă Git din repo-urile alese dă eroarea `bad config line`, iar uneori Git citește altă cale, fără eroare (`\t` devine tab).
- O nouă copiere din 2.2 readuce calea implicită, deci o schimb din nou.
- Pentru un repo cu altă soluție rulez comanda de mai jos în folderul lui. Are prioritate față de fișier, rămâne și după o nouă copiere și nu ajunge în push. O cale relativă pornește din rădăcina repo-ului.

```powershell
git config commit-guard.solution "src/Portal.sln"
```

Ce compilează `guard-build`:

- Dacă soluția din configurație e în alt repo decât cel în care comit, nu compilează nimic, lasă commitul să treacă și scrie `build not checked`. O soluție care nu e în niciun repo (de exemplu una din folderul de deasupra lor) se compilează la orice commit.
- Într-un worktree compilează soluția din worktree, nu pe cea din checkout-ul principal.
- Compilează fișierele de pe disc, nu doar ce e în commit. Dacă uit să adaug un fișier nou, buildul e verde la mine și roșu la colegi.
- Fiecare commit durează cât un `dotnet build`.
- Dacă soluția mea se compilează doar cu MSBuild din Visual Studio (proiecte vechi .NET Framework), înlocuiesc `dotnet build` în `commit-guard.sh`.

Ce refuză `guard-secrets`:

- Caută cu tiparele din `/secrete`, dar numai în rândurile pe care le adaugă commitul. O parolă veche din același fișier nu îl oprește. Refuză și un `.pfx`, `.p12`, `.jks`, `.keystore` sau `.kdbx`.
- Arată fișierul, linia și numele (`Password`), nu și valoarea.
- Lasă să treacă ce se vede că nu e secret: o variabilă (`${DB_PASSWORD}`), un cuvânt banal (`changeme`, `test123`), un token sau o cheie de cel mult 15 litere, fără cifre, un număr de versiune, un nume ca `TokenUrl` și fișierele `.min.js` sau `.map`. Deci o valoare inventată pentru un test trebuie să arate că e inventată. Agentul află asta din mesajul de refuz.
- Dacă refuză ceva ce nu e secret, comit eu, cu `git manual` (mai jos).
- Are nevoie de `tipare.txt`, din folderul skill-ului `secrete` (2.2). Fără el refuză orice commit.
- Adaugă cam o jumătate de secundă la fiecare commit.

Ce refuză `guard-language`:

- Caută literele `ă`, `â`, `î`, `ș` și `ț` în mesajul commitului și în comentariile pe care le adaugă, în fișierele obișnuite de cod și de configurare: C#, JavaScript, Razor, SQL, XML, YAML, PowerShell și altele. Arată fișierul și linia.
- Nu prinde româna scrisă fără diacritice și nici numele testelor, ale fișierelor sau ale branchurilor. Pe acelea le văd la review.
- Lasă să treacă textele din cod (`"Prețul nu poate fi negativ."`), documentele și comentariile vechi, și când sunt mutate. La fel un text pus între ghilimele într-un comentariu sau în mesaj.
- Refuză și un nume de persoană scris cu diacritice într-un comentariu. Îl scriu fără ele sau comit eu, cu `git manual` (mai jos).

Hookurile verifică orice commit din folderul ăla, și pe ale mele: Git nu poate ști sigur dacă a comis agentul sau eu.

**Commit de mână, fără verificările mele:**

```powershell
git manual -m "Mesajul meu"
```

`git manual` vine odată cu hookurile și e un `git commit` obișnuit, cu toate opțiunile lui. Sare doar peste verificările mele; hookurile repo-ului rulează. `guard-secrets` caută și atunci, dar numai mă avertizează, ca să nu-mi scape o parolă când sar peste altă verificare. Dacă îl încearcă agentul, VS Code îmi cere aprobarea, pentru că nu e în lista din 2.1. Alte variante:

- `git commit --no-verify` sare peste toate hookurile, și peste ale repo-ului.
- Din interfața VS Code: pun `"git.allowNoVerifyCommit": true` în setări, apoi `Ctrl+Shift+P` > **Git: Commit (No Verify)**. Sare tot peste toate.

**Oprirea și pornirea verificării de build**, peste tot, dintr-un repo din folderul ales:

```powershell
git build-check-off
```

```powershell
git build-check-on
```

- Celelalte verificări rămân active. Setarea se păstrează și după o nouă copiere din 2.2.
- `git hook list pre-commit` arată `disabled` lângă `guard-build` cât timp e oprit.
- Doar pentru un commit: `git -c hook.guard-build.enabled=false commit -m "Mesajul meu"`.
- Un repo în care am setat `hook.guard-build.enabled` (mai jos) nu ține cont de scurtături. Ca să le urmeze din nou: `git config --unset hook.guard-build.enabled`, din folderul lui.

**Oprire** într-un singur repo, din folderul lui, separat pentru fiecare hook (cu `true` în loc de `false` îl pornesc la loc):

```powershell
git config hook.guard-branch.enabled false
```

```powershell
git config hook.guard-secrets.enabled false
```

```powershell
git config hook.guard-language.enabled false
```

```powershell
git config hook.guard-build.enabled false
```

```powershell
git config hook.guard-message.enabled false
```

**Oprire** peste tot, cu același folder ca la activare:

```powershell
git config --global --unset-all "includeIf.gitdir/i:D:/work/.path"
```

**Ce nu verifică hookurile:** dacă testele sunt verzi și ce ajunge pe un branch altfel decât prin `git commit`: `git merge` (și când face un merge commit), `git pull`, `git cherry-pick`, `git revert`, `git am`, `git rebase` și `git reset`. La ele Git nu rulează `pre-commit`, iar la `cherry-pick` și `revert` nici `commit-msg`, deci nici mesajul adus așa nu e verificat. O parolă ajunsă așa pe branch o găsește `/secrete`, înainte de push. Testele le urmăresc în raportul agentului și la review. Pentru celelalte VS Code îmi cere aprobarea de fiecare dată (2.1).

### 2.4 Verificare

1. `git --version` arată minimum 2.54. O versiune mai veche ignoră hookurile fără niciun mesaj.
2. Într-un repo din folderul ales, `git hook list pre-commit` arată `guard-branch`, `guard-secrets`, `guard-language` și `guard-build`, iar `git config commit-guard.solution` arată calea soluției mele.
3. Într-o sesiune Copilot nouă, `/` arată cele opt skills, iar la întrebarea „Ce reguli am pentru commituri?” agentul le știe.
4. După primul commit al agentului, `git log -1 --format=%B` nu conține `Co-authored-by`.

### 2.5 Folderul personal `.arch/`, cu un folder mai sus de repo

```
D:/work/
├── billing-api/                 # repo-ul, neatins
├── customer-portal/             # alt repo
└── .arch/
    ├── billing-api/
    │   ├── ARCHITECTURE.md      # harta de ansamblu
    │   ├── billing.md           # hărți de zonă (câte una pe zonă)
    │   ├── payments.md
    │   └── plans/
    │       └── reducere-procentuala.md   # planuri de implementare
    └── customer-portal/
        └── ARCHITECTURE.md
```

- Skill-urile găsesc singure folderul și îl creează la prima salvare. În repo nu scriu nimic, deci nu mai e nevoie de `.gitignore` sau `.git/info/exclude`.
- Fiecare repo are subfolderul lui, cu numele folderului în care e clonat. Dacă redenumesc sau mut clona, fac la fel și cu subfolderul.
- Worktree-urile unui repo folosesc aceleași hărți, cele ale checkout-ului principal.
- Într-un submodul skill-urile cu hărți se opresc și îmi spun: folderul calculat ar ajunge în repo-ul părinte. Acolo lucrez pe o clonă separată a submodulului.
- `git clean -fdx` în repo nu atinge hărțile.
- `.arch/` e în afara workspace-ului, deci agentul nu-l găsește singur. Skill-urile știu unde e; în prompturile fără skill scriu calea absolută.
- Nu modific `.github/copilot-instructions.md` sau alte fișiere comune.

**Permisiuni.** Pentru fișiere din afara workspace-ului Copilot cere aprobare, separat la citire și la scriere. Ca să nu mă întrebe mereu, aleg de prima dată variantele pentru folder: **Always Allow Reading Files in billing-api** și **Always Allow Edits in billing-api** ([documentația VS Code](https://code.visualstudio.com/docs/agents/run/approvals)).

- `billing-api` de acolo e subfolderul din `.arch/`, nu repo-ul. Aprobarea acoperă toate hărțile lui, cu tot cu `plans/`, și o dau o dată pentru fiecare repo.
- Variantele cu numele unui fișier (**Always Allow Edits to ARCHITECTURE.md**) sunt valabile doar pentru fișierul acela.

---

## 3. De ce așa: unde se duc banii

- Copilot taxează pe tokeni, convertiți în AI credits (1 credit = $0.01): input, output, cache read și cache write, la prețurile modelului.
- La lucrul cu agenți, **cache read-ul domină volumul**: la fiecare pas agentul recitește tot contextul. Pe datele mele de acasă era 97.5% din tokeni și ~50% din cost.
- **Thinking-ul se plătește ca output**, care e cea mai scumpă linie.
- Prețuri în Copilot (per 1M tokeni: input / cache read / cache write / output):
  - Fable 5.2: $8 / $0.20 / $10 / $40
  - Opus 5.6: $4 / $0.20 / $5 / $20
  - Sonnet 5.6: $2 / $0.10 / $2.50 / $10
  - Haiku 5.5 (context > 100K): $0.50 / $0.05 / $0.625 / $2.50
- Alegerea modelului reduce costul de cel mult ~2×. Restul economiei vine din **volum**: context mic și sesiuni scurte.
- O rundă de review pe diff e ieftină în valoare absolută (~$0.50–1 cu Opus), deci nu merită un model mai slab. Rundele se adună însă, cu tot cu reparațiile, de aceea la taskurile mecanice sar peste review-ul AI (secțiunea 4).

---

## 4. Cum aleg modelul pentru un task

Patru întrebări:

1. Pot descrie schimbarea și locul unde se face în 1–2 propoziții?
2. Există deja în cod un pattern de copiat?
3. Pot verifica rapid că e corect (teste, build, o privire pe diff)?
4. E o schimbare localizată, fără decizii de design și fără risc de securitate sau de date?

| Răspunsuri „da” | Model |
|---|---|
| toate 4 | Haiku, effort low |
| 2–3 | Sonnet |
| majoritatea „nu” (mai ales 1 și 4) | Opus, de obicei după un `/planifica` |

**Regula pentru cazuri neclare:** încep cu modelul ieftin și trec la unul mai bun după **un singur** eșec. Dacă pe un anumit tip de task Sonnet eșuează în peste jumătate din cazuri, pentru tipul ăla folosesc direct Opus.

**Effort:**
- Default (adaptive): majoritatea taskurilor.
- Low: taskuri mecanice.
- High: planificare, review, debugging cu cauză neclară, decizii de arhitectură.
- xhigh / max: rar; nu din reflex după un eșec. Întâi verific dacă agentului i-a lipsit context.

### Ce agent face review-ul

**Unul puternic, cu effort High**, pornit de la zero, nu cel care a scris codul.

| Taskul | Comanda | Cine face review |
|---|---|---|
| mecanic (redenumiri, texte, configurări) | – | doar eu, la review-ul final |
| cu logică, dar mic și fără risc | `/review-loop medium 1` | Opus · Medium, o rundă |
| obișnuit | `/review-loop` | Opus · High, cel mult două runde |
| unde greșeala costă mult (securitate, migrări, bani, concurență) | `/review-loop fable 3` | Fable · High, cel mult trei runde |

- **De ce puternic:** să găsești un bug subtil în cod care pare corect e, de obicei, mai greu decât să scrii codul după un plan. Review-ul citește puțin (diff-ul și ce e în jurul lui), deci diferența de preț e mică.
- **De ce nu unul slab:** scapă tocmai bugurile pe care le-aș scăpa și eu. În plus, fiecare alarmă falsă o plătesc: sesiunea de implementare o verifică în cod.
- **De ce High:** pentru Opus, Anthropic recomandă Medium ca punct de plecare și mai mult acolo unde câștigul merită costul ([documentația](https://platform.claude.com/docs/en/build-with-claude/effort)). La review merită, pentru că un bug scăpat costă mai mult decât runda. La Fable, High e chiar punctul de plecare recomandat.
- **De ce nu xhigh sau max:** costă mai mult, iar câștigul nu e sigur. La Fable, aceeași documentație spune că cea mai mare parte a câștigului e deja la High. Pentru un review mai bun schimb modelul (`fable`), nu effortul.
- E o recomandare de pornire, nu o măsurătoare pe codul meu. După vreo 10 taskuri mă uit în rapoarte: dacă aproape toate problemele sunt respinse sau `low`, trec taskurile obișnuite pe `medium`; dacă găsesc eu buguri la review-ul final, folosesc `fable` mai des.

---

## 5. Fluxul de lucru

### De la hartă la cod: ce trece de la o comandă la alta

Nimic nu trece prin conversație. Fiecare pas lasă un fișier în `.arch/<repo>/`, iar pasul următor îl citește. De aceea fiecare pas are sesiunea lui, cu modelul potrivit.

| Pas | Comanda | Model · effort | Sesiune | Ce citește | Ce lasă în urmă |
|---|---|---|---|---|---|
| 1 | `/harta` | Sonnet · Medium | nouă | codul, pe sărite | `ARCHITECTURE.md`, harta de ansamblu |
| 2 | `/harta <zonă>`, pe un proiect mare | Sonnet · Medium | nouă | harta de ansamblu și codul zonei | `<zonă>.md`, harta zonei |
| 3 | `/analiza <flux>`, când merită | Opus · High | nouă, câte una pe subiect | hărțile zonei și codul fluxului | analiza completă, doar în chat; după ce confirm, ~30 de rânduri în harta zonei sau într-un fișier nou |
| 4 | `/planifica <cerință>` | Opus · High | nouă | hărțile zonei, găsite după `Area:`, și codul atins de task | planul, în `plans/` |
| 5 | `/implementeaza <plan> branch=<nume>` | Sonnet · Medium | nouă | planul și codul; hărțile nu | commituri pe branch și raportul |
| 6 | `/review-loop` | subagent Opus · High | cea de implementare | diff-ul și planul | reparații comise și raportul |

- **Pașii 1 și 2 îi fac o dată pe repo**, apoi îi țin la zi cu `/refresh-harta` (Sonnet · Medium). Pașii 4–6 îi fac la fiecare task.
- **`/analiza` nu e un pas al fiecărui task.** E cea mai scumpă comandă, deci o folosesc în trei situații: prima dată pe un repo, pentru 1–3 subsisteme importante; înaintea unui task într-un flux complicat sau riscant (bani, concurență, retry-uri); când harta unui subsistem contrazice codul.
- **Ce află `/analiza` ajunge la `/planifica` doar dacă confirm actualizarea de la sfârșit.** Altfel rămâne în chat și se pierde odată cu sesiunea. Întrebările despre analiză le pun în aceeași sesiune.
- **`/planifica` primește doar rezumatul salvat**, nu analiza completă. Un detaliu care contează pentru task și nu a intrat în hartă îl scriu în cerință, la constrângeri.
- **`/implementeaza` citește doar planul.** Invariantele și zonele riscante ajung la el prin punctul lor din plan. Un task mic, dat fără plan, nu vede nimic din hărți.
- **Excepție de la „sesiune nouă”:** dacă taskul e chiar în fluxul pe care tocmai l-am analizat și sesiunea e încă scurtă, pot rula `/planifica` în sesiunea de analiză. Are atunci toată analiza în context și nu mai citește a doua oară aceleași fișiere. Pentru orice alt task, sesiune nouă: altfel plătesc analiza din nou la fiecare pas al planificării.

### Prima dată pe un repo nou

1. **Sonnet · Medium**, sesiune nouă: `/harta`
2. Verific 2–3 afirmații importante deschizând fișierele citate.
3. Pe un proiect mare: `/harta <zonă>` pentru zonele în care lucrez efectiv.
4. **Opus · High**, sesiune nouă pentru fiecare subiect: `/analiza <flux>` pentru 1–3 subsisteme importante. Confirm actualizarea propusă pentru `.arch/`.
5. Urmăresc singur cel puțin un flux concret prin cod, cu harta lângă mine. Rezumatul nu ține loc de înțelegere.

### Pentru fiecare task

1. **Opus · High**, sesiune nouă: `/planifica <cerință>` → plan salvat în `.arch/<repo>/plans/<nume>.md`. Dacă zona taskului nu are hartă, se oprește înainte să citească codul și mă întreabă. Dacă vreau harta, rulez comanda `/harta` pe care mi-o dă într-o sesiune nouă, cu Sonnet, verific harta și îi spun că e gata; planificarea continuă de unde a rămas.
2. Citesc planul și îl corectez dacă e nevoie, mai ales criteriile, deciziile și testele existente pe care agentul are voie să le modifice.
3. Aleg numele branchului: îl creez eu sau îl dau în comandă, ca să-l creeze agentul.
4. **Sonnet · Medium**, sesiune nouă, în folderul repo-ului: `/implementeaza <calea planului> branch=<nume>`. Nu aleg **New Worktree**, pentru că sesiunea ar lucra pe alt branch, făcut de Copilot. Agentul comite singur, când toate testele sunt verzi.
5. Review-ul AI: `/review-loop`, în aceeași sesiune. La un task mecanic sar peste el; unde greșeala costă mult aleg `fable` (secțiunea 4). Dacă la final rămân buguri amânate, hotărăsc ce facem cu ele.
6. Review-ul final pe diff și testarea finală le fac eu, după reparațiile din review-ul AI, pornind de la lista din raportul implementării.
7. **Haiku · Medium**, sesiune nouă: `/secrete`, după ultima reparație, a agentului sau a mea. Caută parole și chei în fiecare commit, pentru că la push pleacă tot istoricul, nu doar diff-ul final.
8. Push și PR: le fac eu.

La review, în loc de `main` pun baza branchului. A doua comandă arată fișierele de teste existente care au fost modificate, redenumite sau șterse; pentru fiecare trebuie să fie un motiv în raport.

```powershell
git diff main...HEAD
```

```powershell
git diff --stat --diff-filter=MDR main...HEAD -- "*Test*"
```

### Pentru PR-ul unui coleg

**Sonnet · Medium**, sesiune nouă, în folderul repo-ului, de pe orice branch: `/pr-review opus high branch=<nume> baza=<nume>`, plus textul tichetului. Citesc problemele, mă uit la fiecare pe pagina PR-ului și pun acolo comentariile cu care sunt de acord.

### Periodic

- **Sonnet · Medium**: `/refresh-harta` o dată la ~2 săptămâni sau înainte de un task într-o zonă care s-a schimbat.

---

## 6. Comenzi și exemple

Tot ce scriu după comandă ajunge la skill ca input, oricât de lung și pe oricâte rânduri. De la 10.000 de caractere în sus, un text lipit devine singur atașament (`Pasted text #1`) și ajunge și el la agent. Dacă îl vreau mereu în mesaj, măresc `chat.pasteAsAttachmentThreshold` în setările VS Code.

### `/harta`: Sonnet · Medium

```
/harta
```

```
/harta src/billing și src/invoices. Mă interesează mai ales cum se generează facturile și legătura cu plățile. Ignoră exporturile PDF.
```

- Fără argument: harta de ansamblu în `.arch/<repo>/ARCHITECTURE.md` (max ~250 de rânduri).
- Cu zonă: `.arch/<repo>/<zonă>.md` (max ~150 de rânduri).
- Pot avea oricâte hărți de zonă, fiecare în fișierul ei. Rândul `Area:` din antet spune ce căi acoperă, iar `/planifica` și `/analiza` citesc doar harta de ansamblu și pe cea a zonei lor.
- Harta e scrisă în engleză.
- Dacă fișierul există deja, întreabă în loc să-l suprascrie.

### `/analiza`: Opus · High

```
/analiza cum trece o plată de la POST /payments până la scrierea în DB, inclusiv retry-urile și ce se întâmplă dacă providerul nu răspunde
```

- Dacă subiectul nu are hartă, se oprește înainte să citească codul și mă întreabă, la fel ca `/planifica`: întâi `/harta`, într-o sesiune nouă cu Sonnet, sau mai departe doar cu codul.
- Dacă salvează ce a aflat într-un fișier nou, îi pune antetul unei hărți de zonă, ca `/planifica` și `/refresh-harta` să-l poată folosi.
- Pentru întrebări ulterioare în aceeași sesiune, răspunde scurt, cu `fișier:linie`.

### `/planifica`: Opus · High

```
/planifica PROJ-1234: Adaugă reducere procentuală pe factură, aplicată înainte de TVA.
Criterii: reducerea apare pe PDF și în API; între 0 și 50%; doar pentru clienții B2B.
Constrângeri: fără migrare de DB dacă se poate.
branch=feature/PROJ-1234-reducere baza=develop
```

- Lipesc textul cerinței, nu doar linkul: agentul probabil nu are acces la tracker.
- `branch=` și `baza=` sunt opționale; le pot da și la `/implementeaza`.
- Planul e scris în engleză, ca harta. Un text pe care îl văd utilizatorii rămâne ca în cerință doar dacă l-am dat cuvânt cu cuvânt; altfel e în limba celorlalte texte din aplicație.

### `/implementeaza`: Sonnet · Medium

```
/implementeaza D:/work/.arch/billing-api/plans/reducere-procentuala.md branch=feature/PROJ-1234-reducere baza=develop
```

- Calea absolută o copiez din răspunsul de la `/planifica`. Pot și să atașez planul cu **Add Context** (`+`) > **Files**, care acceptă fișiere din afara workspace-ului. Pentru un task mic scriu direct cerința în locul căii.
- `branch=` e numele ales de mine. Dacă branchul există, lucrează pe el; dacă nu, îl creează din `baza=`. Dacă sunt deja pe branchul făcut de mine, nu trebuie să-l scriu. Un nume nu inventează niciodată.
- Se oprește și mă întreabă dacă testele erau roșii înainte să înceapă, dacă ar trebui să modifice un test pe care planul nu îl numește sau dacă planul contrazice codul.
- Nu face push și nu face merge.

### `/review-loop`: cel care face review e implicit Opus · High

```
/review-loop
```

```
/review-loop fable 3 plan=D:/work/.arch/billing-api/plans/reducere-procentuala.md
```

```
/review-loop gpt-6.2-sol
```

```
/review-loop raport
```

- Îl chem în sesiunea de implementare. Review-ul îl face un subagent nou, care primește **doar** diff-ul și planul, nu istoricul conversației. Așa rămâne independent. Sesiunea verifică ce a găsit, repară și comite.
- Implicit face cel mult două runde: una pe tot diff-ul, una pe reparații. Un număr în comandă schimbă limita.
- **Repară tot ce e ușor de reparat, și problemele `low`**, apoi mai cere o rundă de review, cât permite limita. Face și o reparație grea, când bugul contează pentru utilizatori sau când codul devine mai curat. Amână doar ce ar face codul mai urât și mult mai greu de întreținut pentru un bug care contează prea puțin, și merge mai departe cu restul. Un `if` în plus nu e un motiv, iar pe cele `critical` și `high` nu le amână niciodată din cauza asta. La final îmi explică fiecare bug amânat: când apare, ce înseamnă dacă rămâne, ce variante sunt (rămâne așa, îl repară sau simplificăm ceva) și pe care o recomandă.
- **Nu schimbă singur regulile aplicației.** Dacă orice reparație ar schimba ce trebuie să facă aplicația, de exemplu o regulă din documentație, mi-o propune la final, oricât de grav ar fi bugul. Unde nu scrie nicăieri ce trebuie să se întâmple, alege el și îmi spune ce a presupus.
- Răspund scurt, de exemplu `1c, 3b`. Repară ce am ales și mai cere un review pe reparațiile astea, chiar dacă s-a atins limita de runde. În tabel, runda aceea are rândul ei, cu bold.
- Testul care reproduce un bug poate lipsi doar când ar trebui să măsoare ceva greu de măsurat: timpi reali, stări interne, un caz extrem de greu de reprodus. Dacă e nevoie, agentul face codul de producție mai testabil. Bugul e reparat oricum, iar raportul spune ce teste lipsesc, de ce și cum a verificat reparația. În restul sesiunilor regula rămâne: întâi testul.
- Cu `raport` face o singură rundă și nu modifică nimic.
- Pentru schimbări critice (securitate, migrări de date, bani, concurență): `fable` în loc de Opus.
- Merge și cu un model OpenAI, ca review-ul să vină de la alt furnizor decât implementarea: `gpt-6.2-sol` cere exact versiunea aceea, `gpt-sol` pe cea mai nouă din familie. Fără model în comandă rămâne `opus`, chiar dacă sesiunea rulează pe GPT.
- Review-ul automat pe PR-uri: modelul îl alege GitHub; dacă adminul permite, effort **Balanced**, nu Lite.

### `/secrete`: Haiku · Medium

```
/secrete
```

```
/secrete baza=release/2.3
```

- Îl rulez chiar înainte de push. O parolă adăugată într-un commit și ștearsă în altul nu apare în diff-ul final, dar ajunge pe server odată cu istoricul. De aceea caută în fiecare commit al branchului, apoi în ce nu e comis încă: în stage, pe disc și în fișierele noi.
- Doar citește și raportează. Pentru fiecare problemă îmi spune fișierul și linia, commitul, dacă mai e în ultima versiune și dacă a ajuns pe server. Cum schimb valoarea și cum curăț istoricul hotărăsc eu.
- **Dacă a ajuns pe server, schimb valoarea.** Curățarea istoricului nu e de ajuns: între timp a putut s-o copieze cineva. Dacă e doar la mine, o scot din istoric și rulez `/secrete` din nou.
- Valorile nu ajung la agent, nici în chat, nici în jurnalul sesiunii: comanda afișează doar numele (`Password`, `ApiKey`) și locul. Valoarea apare numai când se vede că nu e un secret: o variabilă (`${DB_PASSWORD}`), un cuvânt banal (`changeme`, `test123`) sau, la un token ori o cheie, cel mult 15 litere fără cifre.
- Alege singur baza dintre `develop`, `main` și `master`; pentru alta (`release/…`) o scriu.
- Nu ar trebui să ceară nicio aprobare (de verificat, secțiunea 11). Căutarea e o singură comandă, lungă, pe care agentul o copiază din skill.
- „A ajuns pe server” înseamnă cât știe Git de la ultimul fetch sau push. Commiturile scoase din branch printr-un rebase sau amend nu le mai vede, deși pot fi pe server.
- **Nu găsește orice.** Recunoaște un nume de secret urmat de o valoare și câteva feluri de chei după început. Îi scapă o valoare fără un nume sugestiv, o parolă cu spații, una sub 4 caractere și, scrisă fără ghilimele ca în YAML, una fără nicio cifră. Fișierele binare, cu tot cu cele în UTF-16, le enumeră ca neverificate, în afară de imagini și fonturi.
- Hookul `guard-secrets` (2.3) oprește cele mai multe secrete încă de la commit. `/secrete` rămâne pentru ce trece pe lângă el: `git manual`, merge, cherry-pick, rebase și commiturile de dinaintea hookului. În plus, aici rândurile îndoielnice le judecă agentul, nu un script.
- Tiparele sunt în [tipare.txt](secrete/tipare.txt), același fișier pentru skill și pentru hook. Acolo pot adăuga unul, de exemplu pentru cheile din firma mea; regulile sunt la începutul fișierului. Apoi copiez din nou folderul (2.2).

### `/pr-review`: sesiunea Sonnet · Medium, cel care face review e implicit Opus · High

```
/pr-review opus high branch=feature/PROJ-1250-export baza=develop
```

```
/pr-review fable high branch=feature/PROJ-1250-export baza=release/2.3
PROJ-1250: exportul include și facturile anulate, cu totalul 0. Atenție la fișierele mari.
```

- E pentru PR-urile colegilor și e separat de `/review-loop`: nu are niciun pas care repară, comite sau publică ceva. Îmi dă problemele în ordinea severității, fiecare cu fișierul, linia și un comentariu în engleză. Pe PR le pun eu, pe cele cu care sunt de acord.
- **Nu fac checkout.** Skill-ul citește direct din commiturile de pe `origin`, deci vede exact ce e în PR, iar branchul meu și ce am neterminat în folder rămân neatinse. Cu branchul colegului în checkout, o modificare din greșeală ar ajunge chiar pe el, fără să fiu întrebat: VS Code nu cere aprobare când agentul modifică cod din workspace, iar `git add` și `git commit` le-am aprobat în 2.1.
- Primele două cuvinte sunt modelul și effortul celui care face review, alese ca în secțiunea 4. Oricare poate lipsi.
- `branch=` e branchul PR-ului. `baza=` e branchul în care intră; fără el, skill-ul alege între `develop`, `main` și `master`, deci pentru altul (`release/…`) îl scriu.
- La sfârșit, după un spațiu sau pe un rând nou (`Shift+Enter`), lipesc tichetul din Jira sau descrierea PR-ului, cu tot cu comentariile care schimbă cerința. Fără text, review-ul găsește buguri, dar nu are de unde să știe ce lipsește față de cerință.
- Îmi cere o singură aprobare, pentru `git fetch`. Acolo verific numele celor două branchuri.
- Numărul de commituri și de fișiere de la începutul raportului trebuie să fie cel de pe pagina PR-ului. Dacă nu e, baza e greșită.
- Linia din raport e cea din PR. Fișierul meu de pe disc poate fi altul, deci mă uit pe pagina PR-ului, nu la linkul din chat.
- Nu compilează și nu rulează testele din PR.

### `/refresh-harta`: Sonnet · Medium

```
/refresh-harta
```

```
/refresh-harta billing.md
```

Actualizează incremental, pe baza `git log` / `git diff` de la commit-ul din antetul fiecărei hărți.

---

## 7. Ce scriu după comandă

- **Ce mă interesează și ce să ignore.** Asta reduce cel mai direct tokenii consumați.
- **Constrângerile care nu reies din cod:** decizii de echipă, termene, ce nu am voie să ating.
- **Nu lipesc fișiere mari sau loguri întregi.** Dau calea sau fragmentul relevant.

---

## 8. Cum țin hărțile corecte

- Fiecare hartă are în antet `Verified at commit: <hash> (<data>)`. Așa știu cât e de veche.
- În hărți: **cale + simbol** (`src/payments/service.ts → PaymentService.capture`), **fără numere de linie**, care se strică la primul commit al unui coleg. În chat, numerele de linie sunt ok.
- În hărți intră doar ce se schimbă rar: structură, fluxuri, invariante, convenții. Fără liste de endpoint-uri sau câmpuri.
- Dacă codul contrazice harta, **codul are dreptate**. Skill-urile spun explicit unde apar contradicțiile.
- O hartă greșită e mai rea decât niciuna, deci rulez `/refresh-harta` regulat.

### Cum văd dacă o hartă e depășită

Fără agent, deci fără tokeni. Datele tuturor hărților unui repo:

```powershell
Select-String "Verified at commit" D:\work\.arch\billing-api\*.md
```

E data ultimei verificări, nu a creării, și singură nu spune dacă harta e depășită. Asta văd din folderul repo-ului, cu commitul din antet și calea din `Area:`:

```powershell
git log --oneline 1c47f41..HEAD -- src/payments
```

- Dacă nu afișează nimic, harta e la zi, oricât de veche ar fi data.
- Dacă apar commituri, actualizez doar harta aceea, într-o sesiune nouă cu Sonnet: `/refresh-harta payments.md`.
- Harta de ansamblu nu are `Area:`, deci pentru ea scriu comanda fără cale.

### Ce hărți actualizez

| Comanda | Ce actualizează |
|---|---|
| `/refresh-harta` | toate hărțile din `.arch/<repo>/`, cu tot cu `ARCHITECTURE.md`, dar nu și planurile din `plans/` |
| `/refresh-harta ARCHITECTURE.md` | doar harta de ansamblu |
| `/refresh-harta payments.md` | doar harta unei zone |

- Când am multe hărți, le actualizez separat, doar pe cele depășite. Într-o singură sesiune contextul crește cu fiecare hartă și îl plătesc din nou la fiecare pas.
- Dacă arhitectura s-a schimbat mult (module noi, mutate sau împărțite), o refac de la zero: redenumesc `ARCHITECTURE.md` în `ARCHITECTURE.old`, apoi rulez `/harta`. Dacă fișierul există, `/harta` nu îl suprascrie, ci mă întreabă.
- Copia veche nu trebuie să rămână cu extensia `.md`, altfel `/refresh-harta` o ia drept hartă și o actualizează și pe ea.

---

## 9. Economisire de tokeni

1. **Sesiuni scurte, câte un task pe sesiune.** Sesiunile lungi umflă cache read-ul.
2. **Compactez conversația** (`/compact`) când o sesiune s-a lungit și vreau s-o continui.
3. **Exclud fișierele inutile** din indexare și căutare: `files.exclude` / `search.exclude` pentru build output, logs, lockfiles, fișiere generate.
4. **Nu explorez tot repo-ul pentru fiecare task.** Pornesc de la `.arch/`.
5. **Review-ul AI pe măsura taskului** (secțiunea 4): deloc la cele mecanice, o rundă la cele mici, `fable` doar unde greșeala costă mult.
6. **Urmăresc dashboardul de consum** zilnic în prima săptămână. Dacă depășesc ~$25 pe zi lucrătoare, nu-mi ajunge bugetul pe lună (la ~$500/lună).

---

## 10. Troubleshooting

| Problemă | Ce verific |
|---|---|
| `/harta` nu apare în meniul `/` | Folderul e în `~/.copilot/skills/` și se numește exact ca `name` din `SKILL.md`. Sesiunea folosește harness-ul Copilot. |
| Agentul nu știe regulile de lucru | `copilot-instructions.md` e direct în `%USERPROFILE%\.copilot\`, nu în `skills`. Sesiunea a fost pornită după copiere. |
| Commiturile au încă `Co-authored-by: Copilot` | Setarea din 2.1 e în **User** settings, iar sesiunea a fost pornită după schimbare. |
| Un commit e refuzat cu `commit-guard: …` | Mesajul spune regula. Pentru un commit de mână: `git manual` (2.3). |
| Commit refuzat cu `solution … not found` | Calea din `commit-guard.gitconfig` (2.3). După o nouă copiere din 2.2 e iar cea implicită. |
| Orice comandă Git dă `bad config line` | Calea soluției e scrisă cu `\` în `commit-guard.gitconfig`. O scriu cu `/`. |
| `the build is red`, dar în Visual Studio compilează | Rulez `dotnet build <soluția>` în terminal. Cauze obișnuite: aplicația rulează și ține fișierele din `bin` blocate, sau proiectul are nevoie de MSBuild din Visual Studio (2.3). |
| Hookurile nu rulează sau `git manual` nu există | Versiunea de Git (minimum 2.54) și folderul din comanda de activare: `git hook list pre-commit` trebuie să arate `guard-branch`. |
| Agentul nu găsește hărțile | Subfolderul din `.arch/` se numește exact ca folderul repo-ului. În prompturile fără skill dau calea absolută, ex. `D:/work/.arch/billing-api/ARCHITECTURE.md`. |
| Copilot cere mereu aprobare pentru `.arch/` | Probabil am aprobat fișierul, nu folderul. Aleg varianta pentru folder, separat la citire și la scriere (vezi 2.5). |
| Harta contrazice codul | `/refresh-harta <fișier>` sau, pentru un subsistem, `/analiza`. |
| `/secrete` dă eroarea `Cannot find path … tipare.txt` sau orice commit e refuzat cu `tipare.txt' not found` | Folderul `secrete` lipsește din `.copilot\skills` sau nu e întreg. Îl copiez din nou (2.2). |
| `guard-secrets` refuză ceva ce nu e secret | Într-un test pun o valoare care arată că e inventată (`fake-token`). Altfel comit eu cu `git manual` (2.3). |
| `guard-language` refuză ceva ce nu e în română | E un nume sau un cuvânt străin cu `â` ori `î`. Îl pun între ghilimele (`"…"`) sau comit eu cu `git manual` (2.3). |
| Consum prea mare | Verific durata sesiunilor, modelul ales și effortul. Vezi secțiunea 9. |

---

## 11. Ce trebuie încă verificat

- **Ce modele sunt permise** de policy-ul organizației (Haiku 5.5, Sonnet 5.6, Opus 5.6, Fable 5.2). Opus 5.6 și Fable 5.2 trebuie de obicei activate de un administrator, pentru că la ele Anthropic păstrează implicit prompturile și răspunsurile ([documentația GitHub](https://docs.github.com/en/copilot/reference/ai-models/supported-models)). Dacă Opus 5.6 nu apare în model picker, folosesc Opus 5.5, la același preț.
- **Ce nivele de effort apar** în model picker (low / medium / high / xhigh).
- **Dacă pot salva aprobarea pentru `.arch/`** (Always Allow pe un folder din afara workspace-ului) sau o blochează policy-ul organizației.
- **Dacă setarea de co-autor are efect** la prima sesiune în care agentul comite (pasul 4 din 2.4).
- **Dacă subagentul din `/review-loop` și din `/pr-review` pornește pe modelul și effortul cerute.** Dacă nu le poate alege, skill-ul se oprește și spune ce variante are.
- **Dacă `/pr-review` cere aprobare doar pentru `git fetch`**, cum reiese din regulile din codul VS Code 1.151.1.
- **Dacă un tichet lung, lipit în chat, ajunge întreg la `/pr-review`**, și când devine atașament.
- **Dacă liniile din raportul `/pr-review` sunt cele de pe pagina PR-ului**, mai ales pe Azure DevOps, unde documentația nu spune clar.
- **Dacă `/secrete` rulează fără nicio aprobare**, cum reiese din regulile din codul VS Code 1.151.1, și dacă modelul copiază întocmai comanda lungă.
- **Cât de des refuză greșit `guard-secrets` pe codul meu.** Dacă se întâmplă des, completez cuvintele din `tipare.txt` sau lista de nume din `commit-guard.sh`.
- **Ce versiune de Git e pe calculatorul de la serviciu** (minimum 2.54 pentru hookuri și 2.41 pentru `/secrete`).
