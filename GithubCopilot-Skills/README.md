# Workflow GitHub Copilot: modele, effort și skills personale

Ghid personal pentru lucrul cu GitHub Copilot (VS Code, harness Copilot) cu buget limitat de AI credits.

---

## 1. Rezumat

| Fază | Cum o rulezi | Model | Effort | Sesiune |
|---|---|---|---|---|
| Harta repo-ului | `/harta [zonă]` | Sonnet 5.5 | Medium | nouă |
| Analiză în profunzime | `/analiza <flux/subsistem>` | Opus 5.5 | High | nouă, câte una pe subiect |
| Planificare task | `/planifica <cerință>` | Opus 5.5 | High | nouă |
| Implementare | prompt cu calea planului | Sonnet 5.5 | Medium (default) | nouă |
| Taskuri mecanice | prompt direct | Haiku 5.5 | Low | nouă |
| Review manual | prompt cu diff + plan | Opus 5.5 | High (sau xhigh) | nouă |
| Review critic (securitate, migrări, bani, concurență) | prompt cu diff + plan | Fable | High | nouă |
| Actualizare hartă | `/refresh-harta [fișier]` | Sonnet 5.5 | Medium | nouă |

**Principiu:** modelul scump face partea scurtă și cu impact mare (plan, review). Modelul ieftin face partea lungă, care consumă mulți tokeni (implementarea).

---

## 2. De ce așa: unde se duc banii

- Copilot taxează pe tokeni, convertiți în AI credits (1 credit = $0.01): input, output, cache read și cache write, la prețurile modelului.
- La lucrul cu agenți, **cache read-ul domină volumul**: la fiecare pas agentul recitește tot contextul. Pe datele mele de acasă era 97.5% din tokeni și ~50% din cost.
- **Thinking-ul se plătește ca output**, care e cea mai scumpă linie.
- Prețuri în Copilot (per 1M tokeni: input / cache read / cache write / output):
  - Fable 5: $10 / $1 / $12.50 / $50
  - Opus 5.5: $4 / $0.20 / $5 / $20
  - Sonnet 5.5: $2 / $0.10 / $2.50 / $10
  - Haiku 5.5 (context > 100K): $0.50 / $0.05 / $0.625 / $2.50
- Alegerea modelului reduce costul de cel mult ~2×. Restul economiei vine din **volum**: context mic și sesiuni scurte.
- Review-ul pe diff e ieftin în valoare absolută (~$0.50–1 cu Opus), deci nu merită făcut cu un model mai slab.

---

## 3. Cum aleg modelul pentru un task

Patru întrebări:

1. Pot descrie schimbarea și locul unde se face în 1–2 propoziții?
2. Există deja în cod un pattern de copiat?
3. Pot verifica rapid că e corect (teste, build, o privire pe diff)?
4. E o schimbare localizată, fără decizii de design și fără risc de securitate sau de date?

| Răspunsuri „da” | Model |
|---|---|
| toate 4 | Haiku 5.5, effort low |
| 2–3 | Sonnet 5.5 |
| majoritatea „nu” (mai ales 1 și 4) | Opus 5.5, de obicei după un `/planifica` |

**Regula pentru cazuri neclare:** încep cu modelul ieftin și trec la unul mai bun după **un singur** eșec. Dacă pe un anumit tip de task Sonnet eșuează în peste jumătate din cazuri, pentru tipul ăla folosesc direct Opus.

**Effort:**
- Default (adaptive): majoritatea taskurilor.
- Low: taskuri mecanice.
- High: planificare, review, debugging cu cauză neclară, decizii de arhitectură.
- xhigh / max: rar; nu din reflex după un eșec. Întâi verific dacă agentului i-a lipsit context.

---

## 4. Setup (o singură dată)

### 4.1 Skills personale

Skill-urile stau în folderul personal, deci nu modifică repo-ul și colegii nu le văd:

- macOS / Linux: `~/.copilot/skills/`
- Windows: `%USERPROFILE%\.copilot\skills\`

Structura:

```
~/.copilot/skills/
├── harta/SKILL.md
├── analiza/SKILL.md
├── planifica/SKILL.md
└── refresh-harta/SKILL.md
```

- Numele folderului trebuie să fie identic cu câmpul `name` din `SKILL.md`.
- Toate au `disable-model-invocation: true`: se încarcă doar când le chem cu `/`, deci nu consumă tokeni altfel.
- Un skill nu își alege modelul. **Modelul și effortul le aleg din model picker înainte de comandă.** Hint-ul din chat (`… · Sonnet 5.5, medium`) îmi amintește ce să aleg.

> De ce skills și nu prompt files: prompt files rulează doar în harness-ul Local, care e deprecated și va fi scos în februarie 2027.

### 4.2 Folderul personal `.arch/`, cu un folder mai sus de repo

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
- `git clean -fdx` în repo nu atinge hărțile.
- `.arch/` e în afara workspace-ului, deci agentul nu-l găsește singur. Skill-urile știu unde e; în prompturile fără skill scriu calea absolută.
- Nu modific `.github/copilot-instructions.md` sau alte fișiere comune.

**Permisiuni.** Pentru fișiere din afara workspace-ului Copilot cere aprobare, separat la citire și la scriere. Ca să nu mă întrebe mereu, aleg de prima dată variantele pentru folder: **Always Allow Reading Files in billing-api** și **Always Allow Edits in billing-api** ([documentația VS Code](https://code.visualstudio.com/docs/agents/run/approvals)).

- `billing-api` de acolo e subfolderul din `.arch/`, nu repo-ul. Aprobarea acoperă toate hărțile lui, cu tot cu `plans/`, și o dau o dată pentru fiecare repo.
- Variantele cu numele unui fișier (**Always Allow Edits to ARCHITECTURE.md**) sunt valabile doar pentru fișierul acela.

### 4.3 Mutarea hărților care sunt deja în repo

O fac o singură dată pentru fiecare repo, ca să nu plătesc regenerarea lor. În PowerShell, din rădăcina repo-ului:

```powershell
$dest = "..\.arch\$(Split-Path -Leaf $PWD)"
if (Test-Path $dest) { "Nu mut nimic: $dest e deja acolo." } else {
    New-Item -ItemType Directory -Force ..\.arch | Out-Null
    Move-Item .arch $dest
}
```

Apoi șterg linia `.arch/` din `.git/info/exclude` (sau din `.gitignore`, dacă am pus-o acolo).

---

## 5. Fluxul de lucru

### Prima dată pe un repo nou

1. **Sonnet 5.5 · Medium**, sesiune nouă: `/harta`
2. Verific 2–3 afirmații importante deschizând fișierele citate.
3. Pe un proiect mare: `/harta <zonă>` pentru zonele în care lucrez efectiv.
4. **Opus 5.5 · High**, sesiune nouă pentru fiecare subiect: `/analiza <flux>` pentru 1–3 subsisteme importante. Confirm actualizarea propusă pentru `.arch/`.
5. Urmăresc singur cel puțin un flux concret prin cod, cu harta lângă mine. Rezumatul nu ține loc de înțelegere.

### Pentru fiecare task

1. **Opus 5.5 · High**, sesiune nouă: `/planifica <cerință>` → plan salvat în `.arch/<repo>/plans/<nume>.md`.
2. Citesc planul și îl corectez dacă e nevoie.
3. **Sonnet 5.5 · Medium**, sesiune nouă: implementare pe baza planului.
4. **Opus 5.5 · High**, sesiune nouă: review pe diff față de plan.
5. Repar findings-urile blocker și major (Sonnet, în sesiunea de implementare sau în una nouă).

### Periodic

- **Sonnet 5.5 · Medium**: `/refresh-harta` o dată la ~2 săptămâni sau înainte de un task într-o zonă care s-a schimbat.

---

## 6. Comenzi și exemple

Tot ce scriu după comandă ajunge la skill ca input.

### `/harta`: Sonnet 5.5 · Medium

```
/harta
```

```
/harta src/billing și src/invoices. Mă interesează mai ales cum se generează facturile și legătura cu plățile. Ignoră exporturile PDF.
```

- Fără argument: harta de ansamblu în `.arch/<repo>/ARCHITECTURE.md` (max ~250 de rânduri).
- Cu zonă: `.arch/<repo>/<zonă>.md` (max ~150 de rânduri).
- Harta e scrisă în engleză.
- Dacă fișierul există deja, întreabă în loc să-l suprascrie.

### `/analiza`: Opus 5.5 · High

```
/analiza cum trece o plată de la POST /payments până la scrierea în DB, inclusiv retry-urile și ce se întâmplă dacă providerul nu răspunde
```

Pentru întrebări ulterioare în aceeași sesiune, răspunde scurt, cu `fișier:linie`.

### `/planifica`: Opus 5.5 · High

```
/planifica PROJ-1234: Adaugă reducere procentuală pe factură, aplicată înainte de TVA.
Criterii: reducerea apare pe PDF și în API; între 0 și 50%; doar pentru clienții B2B.
Constrângeri: fără migrare de DB dacă se poate.
```

Lipesc textul cerinței, nu doar linkul: agentul probabil nu are acces la tracker.

### Implementare: Sonnet 5.5 · Medium (fără skill)

```
Implementează planul din D:/work/.arch/billing-api/plans/reducere-procentuala.md. Respectă secțiunea „Ce NU intră în task”. La final rulează testele și lint-ul.
```

Calea absolută o copiez din răspunsul de la `/planifica`. Pot și să atașez planul cu **Add Context** (`+`) > **Files**, care acceptă fișiere din afara workspace-ului.

### Review: Opus 5.5 · High (fără skill)

```
Fă review la `git diff main...HEAD` față de cerința, invariantele și criteriile din D:/work/.arch/billing-api/plans/reducere-procentuala.md. Nu modifica cod. Listează findings cu severitate (blocker/major/minor), fișier:linie și fix propus.
```

- Reviewer-ul primește **doar** diff-ul și planul, nu istoricul conversației de implementare. Așa rămâne independent.
- Pentru schimbări critice (securitate, migrări de date, bani, concurență): Fable în loc de Opus.
- Review-ul automat pe PR-uri: modelul îl alege GitHub; dacă adminul permite, effort **Balanced**, nu Lite.

### `/refresh-harta`: Sonnet 5.5 · Medium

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

---

## 9. Economisire de tokeni

1. **Sesiuni scurte, câte un task pe sesiune.** Sesiunile lungi umflă cache read-ul.
2. **Compactez conversația** (`/compact`) când o sesiune s-a lungit și vreau s-o continui.
3. **Exclud fișierele inutile** din indexare și căutare: `files.exclude` / `search.exclude` pentru build output, logs, lockfiles, fișiere generate.
4. **Nu explorez tot repo-ul pentru fiecare task.** Pornesc de la `.arch/`.
5. **Urmăresc dashboardul de consum** zilnic în prima săptămână. Dacă depășesc ~$25 pe zi lucrătoare, nu-mi ajunge bugetul pe lună (la ~$500/lună).

---

## 10. Troubleshooting

| Problemă | Ce verific |
|---|---|
| `/harta` nu apare în meniul `/` | Folderul e în `~/.copilot/skills/` și se numește exact ca `name` din `SKILL.md`. Sesiunea folosește harness-ul Copilot. |
| Agentul nu găsește hărțile | Subfolderul din `.arch/` se numește exact ca folderul repo-ului. În prompturile fără skill dau calea absolută, ex. `D:/work/.arch/billing-api/ARCHITECTURE.md`. |
| Copilot cere mereu aprobare pentru `.arch/` | Probabil am aprobat fișierul, nu folderul. Aleg varianta pentru folder, separat la citire și la scriere (vezi 4.2). |
| Harta contrazice codul | `/refresh-harta <fișier>` sau, pentru un subsistem, `/analiza`. |
| Consum prea mare | Verific durata sesiunilor, modelul ales și effortul. Vezi secțiunea 9. |

---

## 11. Ce trebuie încă verificat

- **Ce modele sunt permise** de policy-ul organizației (Haiku 5.5, Sonnet 5.5, Opus 5.5, Fable).
- **Ce nivele de effort apar** în model picker (low / medium / high / xhigh).
- **Dacă pot salva aprobarea pentru `.arch/`** (Always Allow pe un folder din afara workspace-ului) sau o blochează policy-ul organizației.
