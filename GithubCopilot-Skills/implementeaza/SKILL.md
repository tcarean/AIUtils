---
name: implementeaza
description: Implementează un plan făcut cu /planifica sau un task mic descris direct, cu testele înaintea codului și cu commituri pe branchul ales de utilizator. Se folosește doar când utilizatorul rulează explicit /implementeaza.
argument-hint: "[calea planului sau taskul] [branch=<nume>] [baza=<branch>] · Sonnet, medium"
disable-model-invocation: true
---

Implementează taskul până la capăt: teste, cod și commituri pe branchul lui. După aceea eu fac review pe diff și testez manual.

Regulile mele despre teste, commituri și istorie („My rules, in every repository”) sunt valabile la fiecare pas. Dacă nu le ai în context, spune-mi și oprește-te: instalarea e incompletă.

## Ce primești

Textul scris de utilizator după comanda `/implementeaza`:

- **Calea unui plan.** Citește-l tot. El hotărăște ce intră în task și ce nu.
- **Sau taskul, descris direct.** Dacă nu reiese când e gata, întreabă-mă înainte să scrii cod.
- **`branch=<nume>`** și **`baza=<branch>`**, opționale. Dacă lipsesc, le iei din plan (`Branch:`, `Base:`).

## 1. Branchul

- Dacă ai un nume, treci pe el: `git switch <nume>`. Dacă nu există, creează-l: `git switch -c <nume> <bază>`. Dacă nu ai o bază, pornește din branchul curent, dar numai dacă e `main`, `master`, `develop` sau `release/*`; altfel întreabă-mă.
- Dacă nu ai un nume, lucrează pe branchul curent, dar numai dacă nu e unul dintre cele patru; altfel întreabă-mă cum se numește.
- Spune-mi într-un rând pe ce branch lucrezi.
- Modificările pe care `git status --short` le arată acum sunt ale mele. Nu le comite, nu le muta, nu le șterge. Dacă sunt în fișiere pe care trebuie să le schimbi, oprește-te și întreabă-mă.

## 2. Starea de pornire

Rulează toate testele cu comanda din plan; fără plan, cu cea din README-ul sau CI-ul repo-ului. Dacă unele pică deja, arată-mi care și oprește-te.

La build și la teste cere output scurt (de exemplu `dotnet test --nologo -v q`). Motivul pentru care pică un test îl vezi rulându-l doar pe el, cu detalii (`-v m` și `--filter`).

## 3. Pe rând, pentru fiecare criteriu de acceptare

Dacă planul grupează sau ordonează altfel criteriile, urmează planul.

1. Scrie testul care îl verifică, cel din plan. Nu adăuga teste necerute doar ca să crească acoperirea.
2. Rulează-l. Trebuie să pice la verificarea din test, nu la compilare: dacă lipsește o clasă sau o metodă, adaugă întâi semnătura goală. Dacă trece din prima, află de ce înainte să mergi mai departe.
3. Scrie codul care îl face să treacă: cât cere criteriul, nu mai mult.
4. Rulează testele atinse. Când ai ajuns la o stare stabilă, rulează toate testele și, dacă sunt verzi, fă commit.

Un criteriu care nu se poate verifica automat intră în lista de testare manuală din raport.

## 4. Dacă planul nu se potrivește cu codul

Codul are dreptate. Dacă abaterea nu schimbă comportamentul cerut, criteriile sau limitele taskului, decide tu și noteaz-o pentru raport. Dacă le schimbă, oprește-te și întreabă-mă, cu varianta pe care o recomanzi.

## La final, în chat

Cel mult ~25 de rânduri:

1. Branchul și commiturile: hash scurt și mesaj.
2. Ce s-a schimbat pentru utilizator și ce nu s-a schimbat, deși cineva s-ar putea aștepta.
3. Testele: comanda și rezumatul ultimei rulări complete; cu ce eroare au picat testele noi înainte de cod, pe scurt, și care au trecut din prima și de ce; testele existente pe care le-ai modificat, fiecare cu motivul, sau „niciunul”.
4. Abaterile de la plan și presupunerile făcute.
5. Ce să testez manual: pași concreți, întâi ce nu acoperă testele automate.
6. Ce a rămas neterminat sau neverificat.
