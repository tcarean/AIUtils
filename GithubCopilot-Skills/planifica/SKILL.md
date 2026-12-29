---
name: planifica
description: Face un plan de implementare pentru un task, pornind de la hărțile personale din folderul .arch/ de lângă repo, și îl salvează tot acolo, în plans/. Se folosește doar când utilizatorul rulează explicit /planifica.
argument-hint: "[cerința, lipită ca text, + constrângeri] [branch=<nume>] [baza=<branch>] · Opus, high"
disable-model-invocation: true
---

Taskul e textul scris de utilizator după comanda `/planifica`. Dacă lipsește, e ambiguu sau îi lipsesc criterii importante, întreabă-mă înainte să faci planul. Nu ghici cerințe. `branch=<nume>` și `baza=<branch>`, dacă apar, sunt branchul pe care se va lucra și cel din care pornește.

## Folderul hărților

Hărțile sunt personale și nu stau în repo, ci cu un folder mai sus, în `<arch>` = `<părintele repo-ului>/.arch/<nume-repo>`.

- Află repo-ul cu `git rev-parse --path-format=absolute --git-common-dir`: e folderul care conține `.git`-ul afișat. Exemplu: `D:/work/billing-api/.git` → `<arch>` = `D:/work/.arch/billing-api`. Nu te lua după folderul curent: poate fi un subfolder sau un worktree.
- Dacă rezultatul nu se termină în `/.git` (într-un submodul, de exemplu), oprește-te și spune-mi: regula ar da un folder greșit.
- Folosește calea absolută. La salvare, creează folderul dacă nu există.
- Scrie doar în `<arch>`. În repo nu crea și nu modifica niciun fișier.
- Dacă accesul la `<arch>` e refuzat, oprește-te și spune-mi. Nu salva în altă parte.

## Pornire

Află ce zonă atinge taskul din numele folderelor și dintr-o căutare scurtă, fără să deschizi încă fișiere din cod. Citește secțiunile relevante din `<arch>/ARCHITECTURE.md` și harta zonei, dacă există. O găsești căutând `Area:` în fișierele `.md` din `<arch>`: rândul ăla spune ce căi acoperă fiecare hartă. Pe celelalte nu le deschide.

Dacă nu există nicio hartă sau cele existente nu spun cum funcționează zona taskului, oprește-te aici și întreabă-mă ce facem:

- **Întâi harta.** Dă-mi comanda gata scrisă: `/harta <căile zonei>`, plus ce interesează taskul (sau `/harta` simplu, dacă repo-ul e mic). O rulez într-o sesiune nouă, cu un model mai ieftin. Când îți spun că e gata, citește harta și continuă de aici.
- **Fără hartă.** Mergi mai departe doar cu codul.

Recomandă-mi una după mărimea zonei: fără hartă, dacă taskul pare să atingă doar câteva fișiere ușor de citit; altfel harta. Amintește-mi că harta merită oricum dacă mai am de lucru acolo. Nu face tu harta în sesiunea asta.

Hărțile pot fi depășite: dacă codul le contrazice, codul are dreptate și îmi spui. Nu explora tot repo-ul; citește doar codul atins de task.

## Planul

Planul va fi executat de un alt model, într-o sesiune nouă, fără acces la acest context. Trebuie să fie complet și concret:

0. Antet: `Branch: <nume>` și `Base: <branch>`, dacă ți le-am dat. Dacă nu, scrie că le aleg eu; nu propune un nume.
1. Rezumatul cerinței, în 2–3 rânduri.
2. Fișierele și simbolurile care se modifică sau se creează, și ce se schimbă în fiecare.
3. Pașii de implementare, în ordine.
4. Deciziile luate: ce ai ales, ce variante ai respins și de ce, câte un rând. Dacă o alegere schimbă ce vede utilizatorul și cerința nu o hotărăște, întreabă-mă înainte de plan, cu varianta pe care o recomanzi. Restul le hotărăști tu.
5. Invariantele și zonele riscante relevante, din hartă și din cod, de care implementarea trebuie să țină cont.
6. Criteriile de acceptare, numerotate și verificabile, fiecare cu un exemplu cu valori concrete: intrarea și rezultatul așteptat. Include și cazurile de eroare.
7. Testele:
   - pentru fiecare criteriu, testul de scris și fișierul lui;
   - testele existente al căror comportament se schimbă intenționat, cu motivul. Executorul are voie să le modifice doar pe acestea; dacă nu e niciunul, scrie asta;
   - comenzile exacte: testele atinse și toate testele.
8. Ce trebuie testat manual: tot ce nu acoperă testele automate.
9. Ce NU intră în task (ca executorul să nu se extindă).

Nu scrie cod de implementare.

## Salvare

Scrie planul în engleză, în `<arch>/plans/<nume-scurt-kebab-case>.md`. Un text pentru utilizatori rămâne neschimbat doar dacă cerința îl dă cuvânt cu cuvânt. Dacă doar îl descrie, formulează-l în limba celorlalte texte din aplicație.

La final, în chat: calea absolută a fișierului (o dau lui `/implementeaza`, într-o sesiune nouă), riscurile principale și întrebările deschise, dacă există.
