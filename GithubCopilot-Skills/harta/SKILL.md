---
name: harta
description: Construiește o hartă personală a repo-ului sau a unei zone din el, în folderul .arch/. Se folosește doar când utilizatorul rulează explicit /harta.
argument-hint: "[zonă opțională, ex. src/billing + ce te interesează] · Sonnet 5.5, medium"
disable-model-invocation: true
---

Construiește o hartă a acestui repo pentru un developer nou în proiect.

## Ce zonă

Zona e textul scris de utilizator după comanda `/harta`.

- **Fără zonă:** hartă de ansamblu a întregului repo, în `.arch/ARCHITECTURE.md`. Dacă repo-ul e mare, rămâi la nivel de top: modulele și relațiile dintre ele, fără să intri în detaliile fiecăruia.
- **Cu zonă:** hartă doar pentru acea zonă, în `.arch/<nume-zonă>.md` (nume scurt, kebab-case, ex. `billing.md`). Citește întâi `.arch/ARCHITECTURE.md` dacă există și nu repeta ce e deja acolo. În afara zonei explorează doar cât să înțelegi interfețele ei cu restul sistemului. Dacă utilizatorul a spus ce îl interesează în mod special, insistă pe acele aspecte.
- Dacă fișierul țintă există deja, nu-l suprascrie. Întreabă-mă și sugerează `/refresh-harta`.

## Context

Folderul `.arch/` e personal, nu e versionat și îl voi folosi ca punct de plecare pentru taskuri viitoare. Nu modifica niciun fișier din afara `.arch/`.

## Cum explorezi (eficient, nu exhaustiv)

- Începe cu README, fișierele de build/config (package manager, Dockerfile, CI, config-uri de mediu) și punctele de intrare.
- Nu citi fiecare fișier. Ignoră cod generat, vendor, lockfiles, build output, fixtures mari.
- Coboară într-un modul doar cât să-i înțelegi responsabilitatea și interfața.

## Reguli de corectitudine

- Fiecare afirmație concretă are referință `cale/fișier` + numele funcției/clasei (ex. `src/payments/service.ts → PaymentService.capture`).
- NU folosi numere de linie în fișier; se schimbă la primul commit al unui coleg.
- Ce n-ai verificat în cod marchezi cu [neverificat]. Nu deduce din nume de fișiere fără să le deschizi.
- Dacă README-ul sau comentariile contrazic codul, codul are dreptate; notează contradicția.

Ce intră în hartă: doar lucruri care se schimbă rar (structură, fluxuri, invariante, convenții). Nu lista fiecare endpoint, câmp sau fișier.

## Structura fișierului

Concis, fără proză de umplutură. Maxim ~250 de rânduri pentru harta de ansamblu, ~150 pentru o hartă de zonă. La o hartă de zonă omite secțiunile care nu se aplică sau care sunt deja în harta de ansamblu.

0. Antet: `Verificat la commit: <hash scurt> (<data>)` și, la o hartă de zonă, `Zonă: <căile acoperite>`. Obține hash-ul cu `git rev-parse --short HEAD`.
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

Scrie fișierul în [engleză/română].

## La final, în chat (nu în fișier)

- cele 5 afirmații de care ești cel mai puțin sigur;
- 3 subsisteme sau zone care merită analizate în detaliu, cu motivul.
