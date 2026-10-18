# Analiza przyjemności gry — piętra 1–10

Stan: 2026-10-19, kod b775bb0 z poprawką warstwy software w FloorStage.qml (0d6b8fb).
Dane: ShotMap każdego piętra oraz GameBot z seedami 7 i 8, po 6 gier na piętro, czyli 12 gier na piętro.
Skrypty: `tmp/tide/fun/fun.py` (raport `tmp/tide/fun/fun-report.txt`), `drains.py`, `longvisit.py`, `stuck.py`.

**Uwaga: fizyka sprzed poprawek.** Piłka ma restitution 0.5, a Box2D v3 miesza odbicie przez max(). Każda ściana i każdy flipper odbija więc jak 0.5. Do tego grawitacja jest ok. 20% za stroma. Po zmianach fizyki tę analizę trzeba powtórzyć. Ten raport jest punktem odniesienia „przed”.

## Jak czytać liczby

**Wizyta.** Bot startuje z dołu schodów. Drain zrzuca piłkę piętro niżej, więc na wyższym piętrze wypadają 1–2 wizyty na grę. Najważniejsza miara to czas jednej wizyty.

**Nagrody.**
- „Przerwa” to mediana czasu między punktowanymi trafieniami elementów piętra.
- „Susza” to najdłuższy czas bez nagrody.
- Kreska oznacza, że w wizytach nie było dwóch nagród z rzędu.

**Klasy utraty piłki.** Wszystkie „L-out” i „R-out” to outlane'y, a wspólna dolna rama jest ta sama na każdym piętrze.

| Klasa | Co się stało | Ocena |
|---|---|---|
| a | Piłka przeszła bez naciśnięcia flippera. Gracz nie miał szans albo nie zdążył. | Najbardziej nieuczciwa |
| b | Naciśnięcie bez kontaktu, czyli spóźnienie albo piłka poza zasięgiem. | |
| c | Kontakt na samym czubku flippera. | Uczciwa |
| d | Flipper uderzył piłkę, a ta i tak spadła: odbicie albo zły kąt. | Uczciwa tylko wtedy, gdy strzał był świadomy. Przy obecnym odbiciu 0.5 piłka często „odskakuje” od flippera. |

**Nagła utrata.** Mniej niż 0,5 s lotu od ostatniego elementu, bez flippera po drodze.

**Zasięg ShotMap.** Zapis L x/y oznacza x trafiających strzałów z lewego flippera, a y to szerokość pasma czasowego. y=1 oznacza „igłę”: działa tylko jeden moment naciśnięcia.

## Tabela zbiorcza

| Piętro | Wizyty | s/wizytę | Przerwa med | Susza max | Drainy/min | a/b/c/d | Nagłe | Trafienia celów | Progres |
|---|---|---|---|---|---|---|---|---|---|
| f1 Parter | 42 | 34 | 7,1 s | 56 s | 1,6 (+22 uratowane) | 11/4/3/20 | 9 | 6% | jackpot 12/12, schody 12/12, done 6/12 |
| f2 Magazyn | 24 | 18 | – | 34 s | 3,2 | 6/5/2/10 | 5 | 6% | jackpot 4/12, schody 1/12 |
| f3 Kuchnia | 17 | **8,6** | – | 20 s | **7,0** | 1/1/2/13 | 1 | 13% | 0 |
| f4 Sypialnia | 12 | 14 | – | 23 s | 4,3 | 5/1/2/4 | 1 | 6% | 0 |
| f5 Radio | 15 | 39 (20 bez pułapki) | – | **297 s** | 1,5 | 3/2/0/9 | 3 | 8% | 0 |
| f6 Warsztat | 15 | 20 | – | 67 s | 3,0 | 2/1/0/12 | 3 | 4% | 0 |
| f7 Mapy | 19 | 22 | – | 55 s | 2,7 | 3/9/2/5 | **7** | 5% | jackpot 10/12, schody 0 |
| f8 Zegar | 14 | 36 | 15,6 s | 52 s | 1,7 | 2/1/4/7 | 3 | 7% | jackpot 12/12, schody 0 |
| f9 Galeria | 14 | 22 | 18,4 s | 29 s | 2,7 | 2/3/0/9 | 4 | 4% | jackpot 7/12, schody 0 |
| f10 Laterna | 13 | 15 | 13,5 s | 26 s | 3,9 | 4/1/1/7 | 5 | 4% | jackpot 4/12 |

Różnorodność to średnia liczba różnych elementów w oknie 30 s. Wynosi: f1 7,6; f2 4,7; f5 2,5; f6 6,2; f7 8,7; f8 7,4; f9 6,3; f10 4,0. Na f3 i f4 nie było ani jednego okna 30 s.

## Piętra — 3 największe problemy i poprawki geometrii

### f1 Parter
1. **Lewy outlane po Kickback L i po StairsLane.** To 6 + 4 drainy. Wyrzut kickbacku i wyjście StairsLane kierują piłkę prosto w lewy outlane.
   Poprawka: przestawić kąt prowadnicy na wyjściu StairsLane w stronę inlane'u. Dodać krótki słupek gumowy między wyjściem StairsLane a wejściem outlane'u. Ściankę nad kickbackiem pochylić tak, żeby wyrzut szedł w środek stołu, a nie wzdłuż lewej ściany.
2. **Prawy outlane po EntryLane (3) i nagłe straty po Slingshot R (4 z 9 nagłych).**
   Poprawka: wylot EntryLane przesunąć tak, żeby piłka wpadała na prawy inlane. Twarz prawego slingshota obrócić o kilka stopni w górę stołu, żeby strzał nie szedł w środek między flippery.
3. **Beczki Z i K są prawie nieosiągalne.** Trafienia 1/119 i 1/46, pasmo 1. Klucz (beczka A) jest łatwy, ale komplet beczek to igły.
   Poprawka: odsunąć Z i K od ścian albo dać przed nimi prowadnicę-lejek z pasa dolnego.

### f2 Magazyn
1. **Lampa (light.2, warunek schodów) to igła.** L 6/1, R 7/1, trafienia 18/326. Schody osiąga 1 gra na 12, więc to główny hamulec całej gry.
   Poprawka: lampę w (84,182) przesunąć na naturalny tor strzału z czubka lewego flippera albo dać przed nią szeroki lejek z dwóch ścianek. Cel ma przyjmować pasmo ≥3.
2. **Drainy przy flipperach po slingshotach.** R-flip 8, L-flip 7, klasa d 10/23. Piłka z slingshota trafia flipper z dużą prędkością i odskakuje.
   Poprawka geometrii: niższy kąt slingshotów. Główna przyczyna to jednak odbicie 0.5 na flipperach (patrz fizyka).
3. **Nagłe straty od „wall” i EntryLane.** Krótkie odbicia od ścian prowadzą prosto w drain.
   Poprawka: zaokrąglić albo przesunąć ścianki przy dolnych bokach, żeby piłka zjeżdżała na inlane, a nie spadała na środek.

### f3 Kuchnia
1. **Najkrótsze wizyty w grze: 8,6 s, 7 drainów/min.** L-out to 10/17 drainów. Ostatnie kontakty to „Flipper L > LowerPlayfield > Gate”, a 3 drainy były w ciągu 5 s od przybycia. Piłka spadająca z f2 ląduje po lewej i zjeżdża w lewy outlane.
   Poprawka: przesunąć punkt wejścia na f3 albo dodać skośną ściankę-odbojnicę nad lewym outlane'em, która zawraca piłkę na inlane.
2. **Brak jackpotu mimo dobrego zasięgu garnków (pasmo 3).** Łańcuch to garnki → drewno → piec → light.3, więc w 8 s wizyty łańcuch się nie domyka.
   Poprawka: piec ustawić na torze powrotu po trafieniu garnków. Odbicie od garnków ma kierować piłkę w piec.
3. **Zero różnorodności.** Nie było żadnego okna 30 s. To skutek punktu 1; najpierw trzeba wydłużyć wizyty.

### f4 Sypialnia
1. **Lampa ma szeroki zasięg (pasmo 4–5), a trafień tylko 10/158.** Cel jest osiągalny, ale bot rzadko ma piłkę pod kontrolą. Klasa a 5/12: piłka przelatuje bez szansy na reakcję.
   Poprawka: dodać boczne ścianki-inlane'y kierujące piłkę na flipper, z którego strzał w lampę (−140,100) jest prosty.
2. **Krótkie wizyty, 14 s, drainy L-flip 6.** Poprawka jak na f2: łagodniejsze odbicie od dolnych elementów, a lewy slingshot z mniejszym kątem.
3. **Pudełko (logbook) prawie nietrafiane: 5 kontaktów w 167 s.**
   Poprawka: przesunąć pudełko bliżej osi stołu albo na tor powrotny z budzika (f4.alarm, najczęstszy kontakt).

### f5 Pokój radiowy
1. **BŁĄD: pułapka na piłkę przy pokrętle.** Piłka stała ~283 s w skrzynce ze ścian wokół spinnera f5.knob (pivot (40,170), ściany x=12 i x=68 od y 142 do 198, dach do (40,214)). Kontakty: Floor05Radio 210, Pivot 172. Strażnik „piłka stoi >3 s poza dziurą” złapałby to.
   Poprawka: usunąć jedną ze ścian bocznych albo rozsunąć skrzynkę tak, żeby między spinnerem a ścianą był prześwit większy niż średnica piłki (24 px). Można też zastąpić dach jedną skośną ścianą, z której piłka zawsze zjeżdża.
2. **Lampa w (−156,120) przy lewej krawędzi to igła.** L 5/1, R 5/1, a to warunek schodów.
   Poprawka: przesunąć lampę ok. 40 px do środka albo dodać lejek z lewej orbity.
3. **Bardzo mała różnorodność (2,5).** Kontakty zjada pokrętło (f5.knob 51), głównie przez pułapkę. Po poprawce 1 trzeba zmierzyć jeszcze raz.

### f6 Warsztat
1. **Lampa (122,40) przy prawej krawędzi to igła.** L 4/1, R 6/1, trafienia 4%.
   Poprawka: przesunąć ją do środka albo dać przed nią prowadnicę z prawej orbity.
2. **Prawy outlane po Gate (5).** Ostatnie kontakty to „Flipper R > LowerPlayfield > Gate”: piłka wraca przez bramkę i spada w prawy outlane.
   Poprawka: zmienić kąt wylotu za bramką (Gate) w stronę inlane'u albo dodać słupek przy wejściu do prawego outlane'u.
3. **Klasa d 12/15: flipper uderza, a piłka i tak spada.** To głównie fizyka (odbicie 0.5). Geometria: imadło (vise, knot = warunek schodów) odbija piłkę prosto w dół. Jego twarz trzeba pochylić tak, żeby odbicie szło w bok stołu.

### f7 Pokój map
1. **Drainy środkiem: 11/19, klasa b 9.** Bot naciska, ale piłka przelatuje między flipperami. Nagłych strat jest 7, najwięcej w grze.
   Poprawka: Bumper (najczęstszy kontakt, 83) i teleskop wyrzucają piłkę pionowo w dół. Przesunąć bumper z osi stołu, żeby odbicia szły na boki i na inlane'y.
2. **Strona (f7.page, warunek schodów) jest nieosiągalna z prawego flippera** (R 0/0, L 1/1).
   Poprawka: przenieść stronę na tor osiągalny z obu flipperów albo dać rampę/lejek z prawej.
3. **Lampa (−142,90) przy lewej krawędzi to igła** (L 3/1, R 3/1).
   Poprawka jak na f5: przesunąć do środka albo dodać lejek.

### f8 Pokój zegarowy
1. **Lampa (−164,240) przy lewej ścianie to igła** (L 2/1, R 5/1). Jackpot jest 12/12 już po 4,9 s, ale schodów 0.
   Poprawka: przesunąć lampę ok. 40 px do środka albo dodać lejek z lewej orbity.
2. **Hamulec (brake, ostatni krok mechanizmu) to igła** (5/109, pasmo 1). Korba (pasmo 7) i olej (pasmo 4) są dobre.
   Poprawka: ustawić hamulec na torze odbicia od korby, żeby łańcuch olej → korba → hamulec płynął.
3. **Koło zębate dominuje (udział 0,37).** Piłka długo krąży po Gear; to przyjemne, ale monotonne.
   Poprawka: zmniejszyć promień koła albo dodać wyjście z koła w stronę lampy lub hamulca.

### f9 Galeria
1. **Osiem warunków schodów.** Szyba pane4 i lina (rope) są nieosiągalne z prawego flippera (R 0/0). Poprawka: pane4 i linę przesunąć na tory osiągalne z obu stron.
2. **Prawy flipper po Slingshot R (6) i lewy outlane po Bumperze (5).**
   Poprawka: obrócić prawego slingshota, a bumper odsunąć od lewej ściany, żeby nie odbijał w lewy outlane.
3. **Szyby pane1 i pane3 to igły** (pasmo 1). Poprawka: rozszerzyć ich cele albo ustawić je w łuku, żeby jeden strzał wzdłuż łuku zaliczał kolejne.

### f10 Laterna
1. **Lampa: 0/21 trafień mimo pasma 3** (warunek „done”). Bot rzadko ma piłkę na flipperze: wizyty 15 s, 3,9 drainów/min. Do sprawdzenia, czy lampa nie jest zasłaniana przez zbiornik.
   Poprawka: zostawić prześwit przed lampą (−70,255).
2. **Nagłe straty od Pivot (3).** Obracany element wyrzuca piłkę prosto w drain.
   Poprawka: zawęzić kąt obrotu albo osłonić dół pivota ścianką.
3. **Mała różnorodność (11,5 kontaktów/min, udział lampy 0,42).**
   Poprawka: dodać jedną orbitę/pętlę przez knot i zbiornik, żeby piłka częściej odwiedzała elementy.

## Ranking według korzyści z poprawki

1. **f5:** pułapka przy pokrętle to błąd, nie trudność. Poprawka jest tania i od razu zmienia odczucie.
2. **f2:** lampa-igła blokuje całą resztę gry (schody 1/12). Każde wyższe piętro widzi gracz, który przeszedł f2.
3. **f3:** wizyty 8,6 s i lewy outlane tuż po przybyciu. Gracz ma wrażenie, że nie miał szans.
4. **f7:** drainy środkiem, nagłe straty i strona nieosiągalna z prawej.
5. **f8:** dobry rytm nagród, wystarczy rozszerzyć lampę i hamulec, żeby schody stały się realne.
6. **f6:** lampa-igła i outlane po bramce.
7. **f9:** za dużo warunków i dwa nieosiągalne z prawej.
8. **f1:** działa, ale lewy outlane po kickbacku i StairsLane psuje start.
9. **f4:** cele osiągalne, problem w kontroli piłki (bardziej fizyka niż geometria).
10. **f10:** mało danych (13 wizyt). Najpierw trzeba poprawić niższe piętra, żeby gracz w ogóle tu docierał.

## Krzywa trudności

Krzywa nie rośnie, tylko ma ścianę zaraz za parterem.
- f1 daje schody w 12/12 gier.
- f2 daje schody w 1/12.
- Na f3–f6 jest zero jackpotów.
- Na f7 i f8 jest znów łatwiej: jackpot 10/12 i 12/12. f8 ma najlepszy rytm nagród (przerwa 15,6 s).

Lampa (light.N) jest warunkiem schodów na każdym piętrze. Na f2, f5, f6, f7 i f8 jest igłą przy krawędzi stołu, więc to ona wyznacza trudność, nie projekt piętra.

Wizyty na f2–f4 i f10 trwają 9–18 s. To za mało, żeby gracz w ogóle przeczytał piętro.

Proponowana kolejność: najpierw lampy z pasmem ≥3 na wszystkich piętrach i osłona outlane'ów przy wejściu na piętro (f3, f6). Potem trudność ma rosnąć liczbą kroków łańcucha, a nie wąskością celów.

## Zastrzeżenie dla f1

Liczby z f1 nie są porównywalne z wyższymi piętrami.
- SavePost uratował 22 piłki, a pierwsze 10 s od wyrzutu jest chronione.
- Wizyty na f1 obejmują też powroty po spadnięciu z wyższych pięter.
- Bot zaczyna partię na f1 od zera punktów i kroków, a na wyższych piętrach startuje ze schodów.

Czas wizyty 34 s i 1,6 drainów/min są więc zawyżone względem tego, co gracz poczuje bez SavePosta.

## Soak

Zobacz raport do opus-beacon. Wynik `bash tmp/tide/soak.sh gdb 10 6` jest w `tmp/tide/soak/soak-gdb/summary.txt`.
