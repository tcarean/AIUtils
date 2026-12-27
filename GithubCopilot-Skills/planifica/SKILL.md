---
name: planifica
description: Face un plan de implementare pentru un task, pornind de la hărțile personale din folderul .arch/ de lângă repo, și îl salvează tot acolo, în plans/. Se folosește doar când utilizatorul rulează explicit /planifica.
argument-hint: "[cerința, lipită ca text, + constrângeri] · Opus 5.5, high"
disable-model-invocation: true
---

Taskul e textul scris de utilizator după comanda `/planifica`. Dacă lipsește, e ambiguu sau îi lipsesc criterii importante, întreabă-mă înainte să faci planul. Nu ghici cerințe.

## Folderul hărților

Hărțile sunt personale și nu stau în repo, ci cu un folder mai sus, în `<arch>` = `<părintele repo-ului>/.arch/<nume-repo>`.

- Află repo-ul cu `git rev-parse --path-format=absolute --git-common-dir`: e folderul care conține `.git`-ul afișat. Exemplu: `D:/work/billing-api/.git` → `<arch>` = `D:/work/.arch/billing-api`. Nu te lua după folderul curent: poate fi un subfolder sau un worktree.
- Folosește calea absolută. La salvare, creează folderul dacă nu există.
- Scrie doar în `<arch>`. În repo nu crea și nu modifica niciun fișier.
- Dacă accesul la `<arch>` e refuzat, oprește-te și spune-mi. Nu salva în altă parte.

## Pornire

Citește secțiunile relevante din `<arch>/ARCHITECTURE.md` și harta zonei atinse, dacă există în `<arch>`. Hărțile pot fi depășite: dacă codul le contrazice, codul are dreptate și îmi spui. Nu explora tot repo-ul; citește doar codul atins de task.

## Planul

Planul va fi executat de un alt model, într-o sesiune nouă, fără acces la acest context. Trebuie să fie complet și concret:

1. Rezumatul cerinței, în 2–3 rânduri.
2. Fișierele și simbolurile care se modifică sau se creează, și ce se schimbă în fiecare.
3. Pașii de implementare, în ordine.
4. Invariantele și zonele riscante relevante, din hartă și din cod, de care implementarea trebuie să țină cont.
5. Criteriile de acceptare, verificabile.
6. Testele de scris sau de actualizat.
7. Ce NU intră în task (ca executorul să nu se extindă).

Nu scrie cod de implementare.

## Salvare

Scrie planul în `<arch>/plans/<nume-scurt-kebab-case>.md`.

La final, în chat: calea absolută a fișierului (o lipesc în sesiunea de implementare), riscurile principale și întrebările deschise, dacă există.
