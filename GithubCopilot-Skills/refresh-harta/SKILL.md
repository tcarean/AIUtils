---
name: refresh-harta
description: Actualizează incremental hărțile personale din .arch/ pe baza commit-urilor apărute de la ultima verificare. Se folosește doar când utilizatorul rulează explicit /refresh-harta.
argument-hint: "[fișier opțional din .arch/, ex. billing.md] · Sonnet 5.5, medium"
disable-model-invocation: true
---

Actualizează hărțile din `.arch/` incremental, nu de la zero. Folderul e personal și nu e versionat.

## Ce actualizezi

- Dacă utilizatorul a scris un fișier după `/refresh-harta`, actualizează doar acel fișier.
- Altfel, actualizează toate fișierele `.md` din `.arch/`, mai puțin cele din `.arch/plans/`.

## Pentru fiecare fișier

1. Citește hash-ul din antet (și, la o hartă de zonă, căile din `Zonă:`).
2. Rulează `git log --oneline <hash>..HEAD` și `git diff --stat <hash>..HEAD`. La o hartă de zonă, restrânge comenzile la căile zonei (`-- <căi>`).
3. Identifică schimbările care afectează ce e descris în hartă: fișiere/module mutate sau redenumite, fluxuri noi, dependențe externe noi, convenții schimbate. Ignoră schimbările care nu ating nimic din hartă.
4. Citește doar codul necesar ca să verifici acele secțiuni.
5. Actualizează doar secțiunile afectate. Păstrează limitele de lungime (~250 de rânduri pentru `ARCHITECTURE.md`, ~150 pentru o zonă). Cale + simbol, fără numere de linie.
6. Actualizează antetul cu noul hash (`git rev-parse --short HEAD`) și data.

Dacă nu s-a schimbat nimic relevant, actualizează doar antetul și spune asta.

Nu modifica fișiere din afara `.arch/`.

## La final, în chat

Pentru fiecare fișier: ce secțiuni ai schimbat și ce n-ai putut verifica.
