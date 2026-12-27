---
name: analiza
description: Analizează în profunzime un flux sau subsistem din cod, pornind de la hărțile personale din folderul .arch/ de lângă repo. Se folosește doar când utilizatorul rulează explicit /analiza.
argument-hint: "[flux sau subsistem, ex. cum trece o plată de la endpoint la DB] · Opus 5.5, high"
disable-model-invocation: true
---

Subiectul analizei e textul scris de utilizator după comanda `/analiza`. Dacă nu a scris nimic sau subiectul e prea vag ca să știi de unde să începi, întreabă-mă înainte să explorezi.

## Folderul hărților

Hărțile sunt personale și nu stau în repo, ci cu un folder mai sus, în `<arch>` = `<părintele repo-ului>/.arch/<nume-repo>`.

- Află repo-ul cu `git rev-parse --path-format=absolute --git-common-dir`: e folderul care conține `.git`-ul afișat. Exemplu: `D:/work/billing-api/.git` → `<arch>` = `D:/work/.arch/billing-api`. Nu te lua după folderul curent: poate fi un subfolder sau un worktree.
- Folosește calea absolută. La salvare, creează folderul dacă nu există.
- Scrie doar în `<arch>`. În repo nu crea și nu modifica niciun fișier.
- Dacă accesul la `<arch>` e refuzat, oprește-te și spune-mi. Nu salva în altă parte.

## Pornire

Citește întâi `<arch>/ARCHITECTURE.md` și, dacă există, harta zonei relevante din `<arch>`. Hărțile pot fi depășite (vezi commit-ul din antet). Dacă codul le contrazice, codul are dreptate: spune-mi explicit unde.

Nu modifica cod. Explorează doar ce ține de acest subiect.

## Ce vreau

1. Traseul pas cu pas, cu `fișier:linie` la fiecare pas.
2. Cum se transformă datele pe traseu și unde se păstrează starea (DB, cache, memorie, cozi).
3. Căile de eroare: ce se întâmplă când pică fiecare dependență; retry, rollback, ce vede utilizatorul.
4. Invariantele: presupunerile pe care se bazează codul și care, dacă le încalci, strici ceva (ordine, unicitate, tranzacții, concurență, autorizare).
5. De ce e făcut așa: separă clar ce reiese din cod/comentarii/commit-uri de ce deduci tu.
6. Unde e riscant să modifici și ce teste acoperă subiectul; ce nu e acoperit.
7. Ce din hărțile din `<arch>` e greșit sau lipsește pentru acest subiect.

Unde n-ai verificat ceva, spune explicit. Nu umple golurile cu presupuneri.

## La final

Propune actualizarea pentru `<arch>`: în harta zonei relevante sau, dacă nu există ori ar deveni prea lungă, într-un fișier nou `<arch>/<subiect>.md`. Maxim ~30 de rânduri noi, cu accent pe invariante și zone riscante. În fișiere scrie în engleză (la o hartă existentă, în limba ei) și folosește cale + simbol, nu numere de linie. Aplic-o doar după ce îți confirm.

Pentru întrebările mele de după, în aceeași sesiune: răspunde scurt, cu `fișier:linie` pentru fiecare afirmație. Dacă n-ai citit codul relevant, citește-l sau spune „nu am verificat”.
