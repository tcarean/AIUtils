---
name: review-loop
description: Review AI pe diff-ul branchului, făcut de un subagent nou. Repară problemele confirmate, dă reparațiile la un nou review și repetă până rămân doar lucruri neimportante sau se termină rundele, apoi raportează. Se folosește doar când utilizatorul rulează explicit /review-loop.
argument-hint: "[opus|sonnet|haiku|fable|gpt-<nume>] [low|medium|high|xhigh|max] [runde] [raport] [plan=<cale>] [baza=<branch>]"
disable-model-invocation: true
---

Regulile mele despre teste, commituri și istorie („My rules, in every repository”) sunt valabile la fiecare reparație.

## 1. Argumentele

Sunt textul scris de utilizator după comanda `/review-loop`. Recunoaște fiecare cuvânt după ce este, în orice ordine:

- **Modelul** care face review: `opus`, `sonnet`, `haiku`, `fable` sau un model OpenAI, scris într-un cuvânt care începe cu `gpt-`: cu versiune (`gpt-6.2-sol`) sau doar familia (`gpt-sol`). Implicit `opus`, orice model ar rula sesiunea asta.
- **Effortul** lui: `low`, `medium`, `high`, `xhigh` sau `max`. Implicit `high`.
- **Rundele**, un număr de la 1 în sus: câte review-uri se fac cel mult, cu tot cu primul. Implicit `2`.
- **`raport`**: o singură rundă și doar raportul. Nu modifici și nu comiți nimic, nici o implementare neterminată sau necomisă din conversația asta: review-ul vede doar ce e deja comis, iar restul mi-l spui.
- **`plan=<cale>`**: planul după care s-a lucrat. Implicit, cel implementat în conversația asta, dacă există.
- **`baza=<branch>`**: implicit, cea din plan. Fără plan, dintre `develop`, `main` și `master` (locale sau de pe `origin`), cea pentru care `git rev-list --count <branch>..HEAD` dă numărul cel mai mic.

Dacă în conversația asta e o implementare neterminată, termin-o întâi (cu `raport`, nu). Spune într-un rând ce ai înțeles: model, effort, runde, bază, plan.

## 2. Ce se compară

Review-ul compară commituri:

- `B0` = `git merge-base <bază> HEAD`; `T0` = `git rev-parse HEAD`.
- Dacă ai în conversația asta o implementare necomisă, comite-o întâi, cu toate testele verzi (cu `raport`, nu). Orice altă modificare necomisă e a mea: nu o atinge și spune-mi că nu intră în review.
- Dacă `git diff --stat <B0> <T0>` e gol, spune-mi și oprește-te.
- Cât ține bucla, doar adaugi commituri: fără amend, rebase sau reset.

## 3. Prima rundă: tot diff-ul

Pornește un subagent nou cu unealta `task`: `agent_type` = `general-purpose`, cu `model` și `reasoning_effort` de la pasul 1. Cer explicit subagentul, modelul și effortul, oricât de mic ar fi diff-ul: review-ul nu trebuie influențat de ce știi din conversație.

La `model` pune cel mai nou model din familia cerută pe care îl acceptă unealta sau, dacă am scris versiunea, exact modelul acela. Dacă nu acceptă modelul, familia sau effortul ori dacă numele OpenAI nu are familie (`gpt`, `gpt-6.2`), spune-mi ce variante sunt și oprește-te. Nu alege altceva în locul meu.

Dă-i codul, nu părerea ta despre el. Promptul lui:

> Cauți buguri într-o schimbare. Doar citești: nu modifici, nu pui în stage și nu comiți nimic.
> Schimbarea e `git diff <B0> <T0>` în `<calea repo-ului>`. Citește în jurul diff-ului cât ai nevoie: fișierele de pe disc sunt în starea `<T0>`, în afară de cele pe care le arată `git status --short`; pe acelea citește-le cu `git show <T0>:<fișier>`.
> Cerința, criteriile de acceptare și invariantele sunt în `<calea planului>`. [doar dacă există un plan]
> Regulile proiectului, dacă există, sunt în `.github/copilot-instructions.md` sau `AGENTS.md`.
> Raportează doar defecte: rezultate greșite, erori neprinse, date pierdute, găuri de securitate, probleme de concurență, resurse neeliberate, contracte încălcate, un criteriu din plan neîndeplinit, un test existent slăbit ca să treacă, o regulă a proiectului încălcată. Fără stil, nume sau gusturi. Raportează ceva numai dacă poți numi o intrare sau o stare concretă în care iese greșit.
> Dă fiecărei probleme o severitate:
> - critical: date pierdute sau stricate, o gaură de securitate, o eroare sau un rezultat greșit fără avertisment pe drumul obișnuit;
> - high: comportament greșit într-un caz realist, un contract încălcat, o problemă de concurență sau de resurse care se va întâmpla;
> - medium: greșit într-un caz rar, dar plauzibil, o eroare care nu se vede, o regulă a proiectului încălcată;
> - low: se poate ignora: un caz improbabil cu efect inofensiv, o mică ineficiență;
> - nit: un comentariu care induce în eroare, o problemă de documentație.
> Răspunde cu o listă numerotată, cele mai grave primele. Pentru fiecare: severitatea, `fișier:linie`, defectul într-o propoziție, scenariul în care iese greșit și reparația propusă. Dacă nu găsești nimic, scrie „Nicio problemă”.

Așteaptă răspunsul lui. Nu face și tu același review.

## 4. Ce faci cu problemele găsite

1. Verifică fiecare problemă în cod: cine face review poate greși. Marcheaz-o **confirmată** sau **respinsă**, cu motivul într-un rând. Îi poți schimba severitatea, cu motiv.
2. Cu `raport`, treci la pasul 6.
3. Dacă nicio problemă confirmată nu e peste `low`, bucla s-a terminat: treci la pasul 6.
4. Altfel repară problemele confirmate peste `low`. Una `low` o repari doar dacă reparația e banală și sigură. Cele `nit` le poți repara oricând, fiindcă nu ating codul. Pentru un bug din cod scrii întâi testul care îl reproduce și pică. Un test existent, slăbit pe branch, îl aduci înapoi la forma din `<B0>` și îmi spui în raport. La final toate testele sunt verzi și reparațiile sunt comise.
5. Dacă asta a fost ultima rundă, treci la pasul 6. Raportul spune că ultimele reparații nu au mai trecut prin review.

## 5. Runda următoare: doar reparațiile

`S` e commitul verificat în runda trecută (la runda 2, `T0`), iar `F` e `git rev-parse HEAD` după reparații. Pornește alt subagent nou, ca la pasul 3, cu același prompt, în afară de:

- schimbarea de verificat e `git diff <S> <F>`, iar `git diff <B0> <F>` e doar context;
- primește lista problemelor reparate, câte un rând, ca să judece dacă fiecare reparație e corectă și completă;
- raportează doar defecte din reparații sau cauzate de ele.

Apoi reia pasul 4.

## 6. Raportul, în chat

Un tabel, cu un rând pentru fiecare rundă:

| Runda | Ce s-a verificat | Critical | High | Medium | Low | Nit | Respinse | Reparate |
|---|---|---|---|---|---|---|---|---|

- Ce s-a verificat: „tot diff-ul” la runda 1, „reparațiile din runda N” după aceea.
- De la Critical la Nit: problemele confirmate în runda aceea.

Apoi:

- de ce s-a oprit bucla: au rămas doar lucruri neimportante sau s-au terminat rundele și, în cazul ăsta, ce reparații nu au fost verificate;
- problemele confirmate și nereparate: severitate, `fișier:linie`, o propoziție;
- problemele respinse: o propoziție și motivul;
- commiturile adăugate: hash scurt și mesaj;
- ce nu ai rulat sau nu ai verificat.
