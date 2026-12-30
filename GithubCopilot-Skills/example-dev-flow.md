# Exemplu: de la un task din Jira la PR

Ce rulez, pas cu pas, din momentul în care am un task de făcut. Explicațiile sunt în ghid: [fluxul de lucru](README.md#5-fluxul-de-lucru) și [alegerea modelului](README.md#4-cum-aleg-modelul-pentru-un-task).

Exemplul: taskul PROJ-1234, în repo-ul `D:/work/billing-api`, cu baza `develop`. Comenzile `/…` le scriu în Copilot, în VS Code, cu folderul repo-ului deschis. Modelul și effortul le aleg din model picker înainte de comandă.

---

## Task obișnuit

### 0. Harta, doar dacă zona nu are încă una

Sesiune nouă, **Sonnet · Medium**:

```
/harta src/billing și src/invoices. Mă interesează cum se calculează totalul și TVA-ul. Ignoră exporturile.
```

Verific 2–3 afirmații din ea în cod. Dacă sar pasul și harta lipsește, `/planifica` se oprește și îmi dă comanda.

### 1. Planul

Sesiune nouă, **Opus · High**. Lipesc textul din Jira, nu linkul:

```
/planifica PROJ-1234: Adaugă reducere procentuală pe factură, aplicată înainte de TVA.
Criterii: reducerea apare pe PDF și în API; între 0 și 50%; doar pentru clienții B2B.
Constrângeri: fără migrare de DB dacă se poate.
branch=feature/PROJ-1234-reducere baza=develop
```

La final primesc calea planului. Îl citesc și îl corectez, mai ales criteriile, deciziile și testele existente pe care agentul are voie să le modifice.

### 2. Implementarea

Sesiune nouă, **Sonnet · Medium**, fără **New Worktree**:

```
/implementeaza D:/work/.arch/billing-api/plans/reducere-procentuala.md
```

Branchul și baza le ia din plan. Scrie testele, apoi codul, comite pe branch și îmi dă o listă cu ce să testez manual.

### 3. Review-ul AI

În aceeași sesiune:

```
/review-loop opus high 4
```

Bugurile mărunte, la care reparația ar face codul mult mai urât, mi le arată la final, cu variante și o recomandare. Răspund de exemplu `1c, 3b`: ce am ales repară și mai trece printr-un review.

### 4. Review-ul meu și testarea manuală

```powershell
git diff develop...HEAD
```

Dacă găsesc ceva, cer reparația în sesiunea de implementare.

### 5. Parole și chei

După ultima reparație, sesiune nouă, **Haiku · Medium**:

```
/secrete
```

### 6. Push și PR

Le fac eu:

```powershell
git push -u origin feature/PROJ-1234-reducere
```

---

## Ce se schimbă la alte tipuri de task

Pașii 4–6 (review-ul meu, `/secrete`, push-ul) rămân la orice task.

### Mic, cu logică, dar fără risc

Fără plan. Sesiune nouă, **Sonnet · Medium**; scriu cerința direct și spun când e gata:

```
/implementeaza PROJ-1301: În exportul CSV, coloana Data să fie yyyy-MM-dd.
Gata când: 5 martie 2026 apare ca 2026-03-05, iar o dată lipsă rămâne goală.
branch=feature/PROJ-1301-data-csv baza=develop
```

Apoi, în aceeași sesiune, o singură rundă de review:

```
/review-loop medium 1
```

### Mecanic (redenumiri, texte, configurări)

Fără plan, fără skill și fără review AI. Sesiune nouă, **Haiku · Low**, prompt direct:

```
PROJ-1310: Redenumește clasa InvoiceMgr în InvoiceManager peste tot, inclusiv în teste. Nu schimba comportamentul.
Lucrează pe branchul feature/PROJ-1310-redenumire, creat din develop.
```

### Riscant (bani, securitate, migrări, concurență)

Înainte de plan, o analiză. Sesiune nouă, **Opus · High**:

```
/analiza cum trece o plată de la POST /payments până la scrierea în DB, inclusiv retry-urile
```

Pun întrebările pe care le mai am și confirm salvarea în hartă de la sfârșit: rezumatul e pentru taskurile viitoare.

Apoi planul, **în aceeași sesiune**. `/planifica` are astfel toată analiza în context, nu doar cele ~30 de rânduri din hartă, și nu mai citește a doua oară aceleași fișiere:

```
/planifica PROJ-1350: Dacă providerul de plăți nu răspunde, plata se reia automat.
Criterii: cel mult 3 reluări; clientul nu e taxat de două ori; după a treia, plata apare ca eșuată.
branch=feature/PROJ-1350-reluare-plata baza=develop
```

- `/implementeaza` rulează tot în sesiune nouă și citește doar planul. De aceea verific că invariantele și zonele riscante din analiză au ajuns în el.
- Fac planul în sesiune nouă doar dacă sesiunea de analiză s-a lungit mult sau taskul e în alt flux. Atunci scriu în cerință, la constrângeri, detaliile din analiză care contează.

Pașii 2–6 rămân la fel, cu un review mai puternic la pasul 3:

```
/review-loop fable 3
```
