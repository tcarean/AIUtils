---
name: analiza
description: Analizează în profunzime un flux sau subsistem din cod, pornind de la hărțile personale din folderul .arch/ de lângă repo. Se folosește doar când utilizatorul rulează explicit /analiza.
argument-hint: "[flux sau subsistem, ex. cum trece o plată de la endpoint la DB] · Opus, high"
disable-model-invocation: true
---

Subiectul analizei e textul scris de utilizator după comanda `/analiza`. Dacă nu a scris nimic sau subiectul e prea vag ca să știi de unde să începi, întreabă-mă înainte să explorezi.

## Folderul hărților

Hărțile sunt personale și nu stau în repo, ci cu un folder mai sus, în `<arch>` = `<părintele repo-ului>/.arch/<nume-repo>`.

- Află repo-ul cu `git rev-parse --path-format=absolute --git-common-dir`: e folderul care conține `.git`-ul afișat. Exemplu: `D:/work/billing-api/.git` → `<arch>` = `D:/work/.arch/billing-api`. Nu te lua după folderul curent: poate fi un subfolder sau un worktree.
- Dacă rezultatul nu se termină în `/.git` (într-un submodul, de exemplu), oprește-te și spune-mi: regula ar da un folder greșit.
- Folosește calea absolută. La salvare, creează folderul dacă nu există.
- Scrie doar în `<arch>`. În repo nu crea și nu modifica niciun fișier.
- Dacă accesul la `<arch>` e refuzat, oprește-te și spune-mi. Nu salva în altă parte.

## Pornire

Află ce zonă atinge subiectul din numele folderelor și dintr-o căutare scurtă, fără să deschizi încă fișiere din cod. Citește secțiunile relevante din `<arch>/ARCHITECTURE.md` și harta zonei, dacă există. O găsești căutând `Area:` în fișierele `.md` din `<arch>`: rândul ăla spune ce căi acoperă fiecare hartă. Pe celelalte nu le deschide.

Dacă nu există nicio hartă sau cele existente nu descriu zona subiectului, oprește-te aici și întreabă-mă ce facem:

- **Întâi harta.** Dă-mi comanda gata scrisă: `/harta <căile zonei>` (sau `/harta` simplu, dacă repo-ul e mic). O rulez într-o sesiune nouă, cu un model mai ieftin. Când îți spun că e gata, citește harta și continuă de aici.
- **Fără hartă.** Mergi mai departe doar cu codul.

Recomandă-mi una: fără hartă, dacă subiectul ține de câteva fișiere ușor de citit; altfel harta. Nu face tu harta în sesiunea asta.

Hărțile pot fi depășite (vezi commit-ul din antet). Dacă codul le contrazice, codul are dreptate: spune-mi explicit unde.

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

Propune actualizarea pentru `<arch>`: în harta zonei relevante sau, dacă nu există ori ar deveni prea lungă, într-un fișier nou `<arch>/<subiect>.md`. Un fișier nou e o hartă de zonă și începe cu antetul ei: `Verified at commit: <hash scurt> (<data>)`, cu hash-ul din `git rev-parse --short HEAD`, și `Area: <căile acoperite>`. Fără el, `/planifica` și `/refresh-harta` nu îl pot folosi. Maxim ~30 de rânduri noi, cu accent pe invariante și zone riscante. În fișiere scrie în engleză (la o hartă existentă, în limba ei) și folosește cale + simbol, nu numere de linie. Aplic-o doar după ce îți confirm.

Pentru întrebările mele de după, în aceeași sesiune: răspunde scurt, cu `fișier:linie` pentru fiecare afirmație. Dacă n-ai citit codul relevant, citește-l sau spune „nu am verificat”.
