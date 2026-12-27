---
name: analiza
description: Analizează în profunzime un flux sau subsistem din cod, pornind de la hărțile personale din .arch/. Se folosește doar când utilizatorul rulează explicit /analiza.
argument-hint: "[flux sau subsistem, ex. cum trece o plată de la endpoint la DB] · Opus 5.5, high"
disable-model-invocation: true
---

Subiectul analizei e textul scris de utilizator după comanda `/analiza`. Dacă nu a scris nimic sau subiectul e prea vag ca să știi de unde să începi, întreabă-mă înainte să explorezi.

## Pornire

Citește întâi `.arch/ARCHITECTURE.md` și, dacă există, harta zonei relevante din `.arch/`. Hărțile sunt personale și pot fi depășite (vezi commit-ul din antet). Dacă codul le contrazice, codul are dreptate: spune-mi explicit unde.

Nu modifica cod. Explorează doar ce ține de acest subiect.

## Ce vreau

1. Traseul pas cu pas, cu `fișier:linie` la fiecare pas.
2. Cum se transformă datele pe traseu și unde se păstrează starea (DB, cache, memorie, cozi).
3. Căile de eroare: ce se întâmplă când pică fiecare dependență; retry, rollback, ce vede utilizatorul.
4. Invariantele: presupunerile pe care se bazează codul și care, dacă le încalci, strici ceva (ordine, unicitate, tranzacții, concurență, autorizare).
5. De ce e făcut așa: separă clar ce reiese din cod/comentarii/commit-uri de ce deduci tu.
6. Unde e riscant să modifici și ce teste acoperă subiectul; ce nu e acoperit.
7. Ce din hărțile din `.arch/` e greșit sau lipsește pentru acest subiect.

Unde n-ai verificat ceva, spune explicit. Nu umple golurile cu presupuneri.

## La final

Propune actualizarea pentru `.arch/`: în harta zonei relevante sau, dacă nu există ori ar deveni prea lungă, într-un fișier nou `.arch/<subiect>.md`. Maxim ~30 de rânduri noi, cu accent pe invariante și zone riscante. În fișiere folosește cale + simbol, nu numere de linie. Aplic-o doar după ce îți confirm.

Pentru întrebările mele de după, în aceeași sesiune: răspunde scurt, cu `fișier:linie` pentru fiecare afirmație. Dacă n-ai citit codul relevant, citește-l sau spune „nu am verificat”.
