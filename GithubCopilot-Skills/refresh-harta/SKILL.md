---
name: refresh-harta
description: Actualizează incremental hărțile personale din folderul .arch/ de lângă repo, pe baza commit-urilor apărute de la ultima verificare. Se folosește doar când utilizatorul rulează explicit /refresh-harta.
argument-hint: "[fișier opțional din .arch/, ex. billing.md] · Sonnet, medium"
disable-model-invocation: true
---

Actualizează hărțile acestui repo incremental, nu de la zero.

## Folderul hărților

Hărțile sunt personale și nu stau în repo, ci cu un folder mai sus, în `<arch>` = `<părintele repo-ului>/.arch/<nume-repo>`.

- Află repo-ul cu `git rev-parse --path-format=absolute --git-common-dir`: e folderul care conține `.git`-ul afișat. Exemplu: `D:/work/billing-api/.git` → `<arch>` = `D:/work/.arch/billing-api`. Nu te lua după folderul curent: poate fi un subfolder sau un worktree.
- Dacă rezultatul nu se termină în `/.git` (într-un submodul, de exemplu), oprește-te și spune-mi: regula ar da un folder greșit.
- Folosește calea absolută. La salvare, creează folderul dacă nu există.
- Scrie doar în `<arch>`. În repo nu crea și nu modifica niciun fișier.
- Dacă accesul la `<arch>` e refuzat, oprește-te și spune-mi. Nu salva în altă parte.

## Ce actualizezi

- Dacă utilizatorul a scris un fișier după `/refresh-harta`, actualizează doar acel fișier din `<arch>`.
- Altfel, actualizează toate fișierele `.md` din `<arch>`, mai puțin cele din `<arch>/plans/`.

## Pentru fiecare fișier

1. Citește hash-ul din antet (și, la o hartă de zonă, căile acoperite).
2. Rulează `git log --oneline <hash>..HEAD` și `git diff --stat <hash>..HEAD`. La o hartă de zonă, restrânge comenzile la căile zonei (`-- <căi>`).
3. Identifică schimbările care afectează ce e descris în hartă: fișiere/module mutate sau redenumite, fluxuri noi, dependențe externe noi, convenții schimbate. Ignoră schimbările care nu ating nimic din hartă.
4. Citește doar codul necesar ca să verifici acele secțiuni.
5. Actualizează doar secțiunile afectate, în limba în care e scris fișierul. Păstrează limitele de lungime (~250 de rânduri pentru `ARCHITECTURE.md`, ~150 pentru o zonă). Cale + simbol, fără numere de linie.
6. Actualizează antetul cu noul hash (`git rev-parse --short HEAD`) și data.

Dacă nu s-a schimbat nimic relevant, actualizează doar antetul și spune asta.

## La final, în chat

Pentru fiecare fișier: ce secțiuni ai schimbat și ce n-ai putut verifica.
