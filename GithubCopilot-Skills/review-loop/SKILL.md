---
name: review-loop
description: Review AI pe diff-ul branchului, făcut de un subagent nou. Repară ce merită reparat, dă reparațiile la un nou review și repetă până nu mai rămâne nimic de reparat sau se termină rundele, apoi raportează, cu bugurile pe care le hotărăște utilizatorul. Se folosește doar când utilizatorul rulează explicit /review-loop.
argument-hint: "[opus|sonnet|haiku|fable|gpt-<nume>] [low|medium|high|xhigh|max] [runde] [raport] [plan=<cale>] [baza=<branch>]"
disable-model-invocation: true
---

Regulile mele despre teste, commituri și istorie („My rules, in every repository”) sunt valabile la fiecare reparație, cu o singură excepție: testul de la pasul 4 care nu merită scris.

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

Scopul: rezolvi singur cât mai mult, fără să mă întrebi, iar codul rămâne curat. Cât de grea e o reparație nu contează. Una ușoară n-o ocolești niciodată, oricât de mică ar fi problema. Una grea merită făcută când bugul contează pentru cine folosește aplicația sau când codul devine mai curat și mai ușor de întreținut. Îmi lași mie doar ce ar face din cod o mizerie pentru un câștig mic și ce ar schimba regulile aplicației.

1. Verifică fiecare problemă în cod: cine face review poate greși. Marcheaz-o **confirmată** sau **respinsă**, cu motivul într-un rând. Îi poți schimba severitatea, cu motiv.
2. Cu `raport`, treci la pasul 6.
3. Dintre cele confirmate, alege-le pe cele pe care le **amâni**, după regula de mai jos: rămân nereparate și hotărăsc eu la final. Nu te opri ca să mă întrebi; bucla merge mai departe cu restul.
4. Dacă nu a rămas de reparat nicio problemă confirmată, bucla s-a terminat: treci la pasul 6.
5. Altfel repară, cât mai simplu și mai curat, toate problemele confirmate pe care nu le-ai amânat, și pe cele `low` și `nit`. Pentru un bug din cod scrii întâi testul care îl reproduce și pică. Un test existent, slăbit pe branch, îl aduci înapoi la forma din `<B0>` și îmi spui în raport. La final toate testele sunt verzi și reparațiile sunt comise.
6. Apoi dă reparațiile la review: pasul 5. Doar în două cazuri treci direct la pasul 6: dacă asta a fost ultima rundă, iar raportul spune că ultimele reparații nu au mai trecut prin review, sau dacă ai reparat doar probleme `nit`, care nu ating codul.

**Ce amâni.** Doar două feluri de probleme. Primul: reparația strică în cod mai mult decât merită bugul, adică sunt adevărate amândouă:

- **Bugul contează prea puțin pentru cine folosește aplicația:** problema e `low` sau bugul apare doar într-un caz rar și are efect mic. Una `critical` sau `high` nu intră niciodată aici, și nu-i cobori severitatea ca să încapă.
- **Reparația face codul mai urât și mult mai greu de întreținut:** chiar și cea mai simplă reparație adevărată pe care o găsești înseamnă verificări în mai multe locuri sau o stare ori un mecanism doar pentru cazul ăsta, cu bugurile lor. Nu te opri la ce propune review-ul: și o simplificare a codului e o reparație, dar înlocuirea unui bug cu altul nu e. Un `if` în plus sau câteva rânduri într-un singur loc nu sunt niciodată prea mult.

Dacă e adevărată doar una, repară bugul. Pune-ți din nou ambele întrebări pe parcursul reparației și la fiecare rundă. Când o rundă găsește buguri într-o stare sau într-un mecanism adăugat de o reparație mai veche, nu le petici din reflex: dacă bugul pentru care a fost făcută contează prea puțin, scoate toată reparația și amână bugul acela.

Al doilea: orice reparație adevărată schimbă ce trebuie să facă aplicația, de exemplu o regulă din documentație sau din plan. Asta hotărăsc eu, oricare ar fi severitatea, deci caută întâi o reparație care păstrează regula. Unde nu scrie nicăieri ce trebuie să se întâmple, ca la media fără nicio comandă, nu schimbi nicio regulă: alege cel mai simplu comportament care are sens și spune-mi în raport ce ai presupus.

**Ce test nu scrii.** De regulă scrii testul care reproduce bugul. E normal să schimbi codul de producție ca să fie testabil și e normal ca un test să aibă nevoie de pregătire, cât timp amândouă sunt curate și ușor de întreținut.

Îl lași nescris, deși regulile mele îl cer, doar când testul în sine ar trebui să măsoare ceva greu de măsurat: timpi reali, stări interne, un caz extrem de greu de reprodus, cum ar fi o anumită ordine a firelor de execuție. Un astfel de test e instabil („flaky”) sau se strică la orice schimbare a codului. Vezi întâi dacă un cod mai testabil îl face ușor de măsurat: un timp se verifică ușor când testul controlează ceasul. Dacă totuși îl lași nescris, bugul îl repari oricum, verifici altfel reparația și treci testul în raport. Regulile despre testele existente rămân neschimbate.

## 5. Runda următoare: doar reparațiile

`S` e commitul verificat în runda trecută (la runda 2, `T0`), iar `F` e `git rev-parse HEAD` după reparații. Pornește alt subagent nou, ca la pasul 3, cu același prompt, în afară de:

- schimbarea de verificat e `git diff <S> <F>`, iar `git diff <B0> <F>` e doar context;
- primește lista problemelor reparate, câte un rând, ca să judece dacă fiecare reparație e corectă și completă;
- primește și lista problemelor amânate și a testelor nescrise, ca lucruri știute și lăsate așa intenționat; altfel le raportează din nou;
- raportează doar defecte din reparații sau cauzate de ele.

Apoi reia pasul 4.

## 6. Raportul, în chat

Un tabel, cu un rând pentru fiecare rundă:

| Runda | Ce s-a verificat | Critical | High | Medium | Low | Nit | Respinse | Reparate | Amânate |
|---|---|---|---|---|---|---|---|---|---|

- Ce s-a verificat: „tot diff-ul” la runda 1, „reparațiile din runda N” după aceea.
- De la Critical la Nit: problemele confirmate în runda aceea. Reparate și Amânate: câte dintre ele ai reparat și câte ai lăsat să le hotărăsc eu; împreună sunt toate.

Apoi:

- de ce s-a oprit bucla: nu a mai rămas nimic de reparat sau s-au terminat rundele și, în cazul ăsta, ce reparații nu au fost verificate;
- cu `raport`, problemele confirmate: severitate, `fișier:linie`, o propoziție;
- problemele respinse: o propoziție și motivul;
- testele nescrise: pentru ce bug, de ce și cum ai verificat reparația în loc;
- commiturile adăugate: hash scurt și mesaj;
- ce nu ai rulat sau nu ai verificat.

La sfârșit, dacă există, **problemele amânate**, numerotate, cele mai grave primele. Hotărăsc doar din textul ăsta, fără să deschid codul, deci la fiecare spune pe înțeles:

- severitatea, `fișier:linie` și defectul, într-o propoziție;
- când apare: cazul concret și cât de probabil e;
- ce înseamnă dacă rămâne: ce iese greșit atunci, pentru cine și dacă ar observa cineva;
- variantele: **a)** rămâne așa; **b)** o repari: ce presupune, ce complică sau pune în pericol și ce ar face altfel aplicația; **c)** simplifici ceva (codul, comportamentul sau cerința) astfel încât cazul să nu mai poată apărea sau să nu mai conteze, de exemplu refuzi intrarea cu o eroare clară, și la ce renunț pentru asta. Dacă nu se poate simplifica nimic, spune-mi;
- ce variantă recomanzi și de ce.

Încheie cu întrebarea: pe care le repari și în ce variantă (îți pot răspunde scurt: `1c, 3b`). Până răspund, nu repara niciuna.

## 7. Încă o rundă, pentru ce aleg eu

Când aleg să repari ceva din ce a rămas nereparat:

1. Repară în varianta aleasă de mine, după regulile de la pasul 4, și comite.
2. Dă reparațiile la review: încă o rundă, ca la pasul 5, chiar dacă s-a atins limita. `S` e ultimul commit verificat, deci intră și reparațiile pe care nu le-a văzut încă nicio rundă. Spune-i subagentului ce variantă am ales la fiecare, ca să nu raporteze ce am acceptat să pierd.
3. Cu ce găsește continui de la pasul 4: dacă limita mai permite o rundă, bucla merge mai departe; dacă nu, asta a fost ultima.
4. Raportează ca la pasul 6, în același tabel: rândurile vechi rămân cum erau, iar runda asta primește un rând nou, cu **bold**. Cifrele lui numără doar ce a găsit review-ul ăsta, iar „Ce s-a verificat” spune pentru ce a fost: „reparațiile alese de tine după buclă: 1c, 3b”. Sub tabel, doar ce e nou.
