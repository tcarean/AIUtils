---
name: harta
description: Construiește o hartă personală a repo-ului sau a unei zone din el, în folderul .arch/ de lângă repo. Se folosește doar când utilizatorul rulează explicit /harta.
argument-hint: "[zonă opțională, ex. src/billing + ce te interesează] · Sonnet, medium"
disable-model-invocation: true
---

Construiește o hartă a acestui repo pentru un developer nou în proiect. O voi folosi ca punct de plecare pentru taskuri viitoare.

## Folderul hărților

Hărțile sunt personale și nu stau în repo, ci cu un folder mai sus, în `<arch>` = `<părintele repo-ului>/.arch/<nume-repo>`.

- Află repo-ul cu `git rev-parse --path-format=absolute --git-common-dir`: e folderul care conține `.git`-ul afișat. Exemplu: `D:/work/billing-api/.git` → `<arch>` = `D:/work/.arch/billing-api`. Nu te lua după folderul curent: poate fi un subfolder sau un worktree.
- Dacă rezultatul nu se termină în `/.git` (într-un submodul, de exemplu), oprește-te și spune-mi: regula ar da un folder greșit.
- Folosește calea absolută. La salvare, creează folderul dacă nu există.
- Scrie doar în `<arch>`. În repo nu crea și nu modifica niciun fișier.
- Dacă accesul la `<arch>` e refuzat, oprește-te și spune-mi. Nu salva în altă parte.

## Ce zonă

Zona e textul scris de utilizator după comanda `/harta`.

- **Fără zonă:** hartă de ansamblu a întregului repo, în `<arch>/ARCHITECTURE.md`. Dacă repo-ul e mare, rămâi la nivel de top: modulele și relațiile dintre ele, fără să intri în detaliile fiecăruia.
- **Cu zonă:** hartă doar pentru acea zonă, în `<arch>/<nume-zonă>.md` (nume scurt, kebab-case, ex. `billing.md`). Citește întâi `<arch>/ARCHITECTURE.md` dacă există și nu repeta ce e deja acolo. În afara zonei explorează doar cât să înțelegi interfețele ei cu restul sistemului. Dacă utilizatorul a spus ce îl interesează în mod special, insistă pe acele aspecte.
- Dacă fișierul țintă există deja, nu-l suprascrie. Întreabă-mă și sugerează `/refresh-harta`.

## Cum explorezi (eficient, nu exhaustiv)

- Începe cu README, fișierele de build/config (package manager, Dockerfile, CI, config-uri de mediu) și punctele de intrare.
- Nu citi fiecare fișier. Ignoră cod generat, vendor, lockfiles, build output, fixtures mari.
- Coboară într-un modul doar cât să-i înțelegi responsabilitatea și interfața.

## Reguli de corectitudine

- Fiecare afirmație concretă are referință `cale/fișier` + numele funcției/clasei (ex. `src/payments/service.ts → PaymentService.capture`).
- NU folosi numere de linie în fișier; se schimbă la primul commit al unui coleg.
- Ce n-ai verificat în cod marchezi cu [unverified]. Nu deduce din nume de fișiere fără să le deschizi.
- Dacă README-ul sau comentariile contrazic codul, codul are dreptate; notează contradicția.

Ce intră în hartă: doar lucruri care se schimbă rar (structură, fluxuri, invariante, convenții). Nu lista fiecare endpoint, câmp sau fișier.

## Structura fișierului

Concis, fără proză de umplutură. Maxim ~250 de rânduri pentru harta de ansamblu, ~150 pentru o hartă de zonă. La o hartă de zonă omite secțiunile care nu se aplică sau care sunt deja în harta de ansamblu.

0. Antet: `Verified at commit: <hash scurt> (<data>)` și, la o hartă de zonă, `Area: <căile acoperite>`. Obține hash-ul cu `git rev-parse --short HEAD`.
1. Scop: ce face sistemul (sau zona), 2–3 rânduri.
2. Rulare locală: build, run, teste, lint (comenzi exacte).
3. Structura directoarelor: câte un rând pentru fiecare.
4. Puncte de intrare: HTTP, CLI, jobs, consumers etc.
5. Module principale: responsabilitate și dependențe între ele.
6. Fluxuri principale: 2–3 fluxuri cheie, pași la nivel înalt cu fișierele și simbolurile implicate.
7. Dependențe externe: DB, cozi, API-uri, servicii; unde e configurat accesul.
8. Convenții: error handling, logging, naming, structura testelor, pattern-uri repetate.
9. Zone riscante / gotchas: cod fragil, fără teste, cu efecte globale.
10. Întrebări deschise: ce n-ai putut lămuri.

Scrie fișierul în engleză, inclusiv titlurile secțiunilor.

## La final, în chat (nu în fișier)

- calea absolută a hărții;
- cele 5 afirmații de care ești cel mai puțin sigur;
- 3 subsisteme sau zone care merită analizate în detaliu, cu motivul.
