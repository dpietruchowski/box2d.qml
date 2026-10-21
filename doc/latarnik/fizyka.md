# Fizyka stołu – prawdziwe wartości i nasze

Skarga właściciela: kulka za bardzo się odbija, trudno ją opanować, a przyspiesza nierówno – raz mocno, raz wcale.
Wymaganie: fizyka ma odpowiadać prawdziwej, a nie liczbom przepisanym z innych gier.
Ten dokument podaje dane fizyczne ze źródłami, nasze stałe i pomiar silnika, który pokazuje, że się zgadzają.
Wszystkie stałe są w jednym miejscu: `src/qml/game/Physics.qml`.
Pomiar robi `src/qml/tools/PhysicsCheck.qml` (patrz „Jak sprawdzić”).

## Skala

- Kulka ma 27 mm średnicy [1]. U nas ma 24 px, więc **1 px ≈ 1,125 mm**.
- Box2D liczy w metrach przy `pixelsPerMeter: 100`. Czas jest prawdziwy, więc 1 px/s odpowiada 1,125 mm/s.
- Stałe nie zależą od szerokości stołu ani od wysokości ekranu. Zmiana rozmiaru stołu nie wymaga przestrajania fizyki.

## Dane fizyczne i nasze stałe

| Wielkość | Dane fizyczne | Było (HEAD) | Jest | Uzasadnienie |
|---|---|---|---|---|
| Kulka | stal, 27 mm, 80 g [1]; pełna kula, I = 2/5·m·r² | – | promień 12 px, gęstość 1 | masa w Box2D nie wpływa na tory kulki odbijającej się od ciał statycznych |
| Nachylenie stołu | 6,5–7° [2] | – | 7° | |
| Przyspieszenie wzdłuż stołu | toczenie bez poślizgu: a = 5/7·g·sin θ [3] = 0,793–0,854 m/s²; ślizg: g·sin θ = 1,196 m/s² | 12 m/s² w jednostkach Box2D = 1200 px/s² ≈ 1,35 m/s² (więcej niż nawet ślizg) | **7,6** = 760 px/s² ≈ **0,855 m/s²** | kulka na stole się toczy, więc 5/7 g sin 7° |
| Odbicie kulki | o odbiciu pary decyduje powierzchnia (patrz „Mieszanie”) | 0,5 | 1,0 (neutralna) | |
| Tarcie kulki | jw. | 0,3 | 1,0 (neutralne) | |
| Ściany i prowadnice | stal o stal e ≈ 0,40–0,44, zależne od prędkości [5][9]; kulka stalowa ogólnie do ≈0,6 [4] | ściana 0,3, ale przy mieszaniu „max” **0,5** | **e 0,4**, tarcie 0,2 | dolna granica pomiaru stal–stal; ściany boczne na stole są obite metalem |
| Gumki (słupki, boki proc) | guma e ≈ 0,77–0,9, maleje z prędkością [6] | 0,6 | **e 0,8**, tarcie 0,8 | środek zakresu; Box2D nie umie zależności od prędkości |
| Guma flippera | ta sama guma co pierścienie, e maleje z prędkością [6] | 0,05, ale przy „max” **0,5**; potem 0,8 | **e 0,5**, tarcie 0,8 | dolna granica gumy przy szybkim uderzeniu, zamiast odbicia zależnego od prędkości (patrz „Mniej odbicia z flippera”); flipper sam odskakuje, więc zmierzone odbicie wynosi 0,43 |
| Bumper (plastik) | aktywny kop cewki | odbicie bierne × 1,3 (miękki × 0,8) | odbicie 0,5 + **kop min. 1300 px/s** (miękki 850) od środka bumpera | cewka nadaje stałą prędkość, niezależną od prędkości wejścia |
| Proca (slingshot) | aktywny kop cewki | odbicie bierne × 1,4 | **kop min. 1300 px/s** tylko ze środka gumki od strony pola (bez 15% z każdego końca), w kierunku normalnej | boki proc to zwykła guma; prawdziwa cewka nie zadziała, gdy kulka muśnie róg gumki |
| Kulka uwięziona | stal o stal | 0,4, ale przy mieszaniu „max” z kulką **0,5** | 0,9 | kulka uderza kulkę: zderzenie prawie sprężyste dwóch hartowanych kul |
| Kształt flippera | okrągła oś, zwężony koniec, gumowy pierścień | prostokąt 84×14 | podstawa r 11,9 px, koniec r 5,95 px, zaokrąglony obrys | ta sama oś i długość |
| Limit prędkości kulki | brak; najszybsza kulka na prawdziwym stole ok. 6–7,6 m/s [7][8] | 1800 px/s ≈ 2,0 m/s | **4500 px/s ≈ 5,1 m/s** | powyżej wszystkiego, co dają flipper i kickery (najwięcej 3783 px/s w 4000 losowych sytuacjach), więc limit niczego nie przycina; patrz „Limit prędkości i celowanie” |
| Krok symulacji | ciągły czas | 1 krok na tik timera (gra zwalniała pod obciążeniem) | krok 1/60 s (4 podkroki) doganiany zegarem, max 4 kroki na tik | nadmiar długu jest porzucany: gra zwalnia, zamiast skakać |

Usunięte bez zastępstwa: nieużywane stałe `woodRestitution`, `metalRestitution`, `targetRestitution`.

## Pomiar silnika (PhysicsCheck)

Narzędzie stawia prawdziwe komponenty gry (`Ball`, `Wall`, `RubberPost`, `Flipper`) w osobnych światach z tymi samymi stałymi co gra i mierzy.
Przeliczenie: 1 px = 1,125 mm.
Kolumna „Prawdziwy stół” pochodzi ze źródeł; „–” oznacza brak danych.

| Wielkość | Prawdziwy stół | Zmierzone w silniku | Wynik |
|---|---|---|---|
| przyspieszenie wzdłuż stołu | toczenie 5/7·g·sin θ [3], θ = 6,5–7° [2]: 0.793–0.854 m/s² (ślizg 7°: 1.196) | 0.855 m/s² | toczenie 7° |
| czas staczania 0.861 m (góra pola → flippery) | toczenie 7°: 1.42 s, 6,5°: 1.47 s; ślizg 7°: 1.20 s | 1.42 s | zgodne (< 3%) |
| odbicie: ściana (prowadnica stalowa) | stal o stal e ≈ 0,40–0,44 [5] | e = 0.40, h₁/h₀ = 0.155 (e² = 0.159) | h₁/h₀ = e² |
| odbicie: gumka (słupek) | guma e ≈ 0,77–0,9, maleje z prędkością [6] | e = 0.80, h₁/h₀ = 0.634 (e² = 0.646) | h₁/h₀ = e² |
| odbicie: guma flippera | ta sama guma co gumki; flipper odskakuje | e = 0.43 (ustawione 0.50), h₁/h₀ = 0.201 (e² = 0.187) | h₁/h₀ = e² |
| czas ruchu flippera (dół → góra) | nie znalazłem opublikowanego pomiaru | 52 ms | brak danych do porównania |
| prędkość końca flippera | – | 2575 px/s = 2.90 m/s | – |
| prędkość kulki po uderzeniu z 50% długości (kulka leży na flipperze) | anegdotycznie do 6–7,6 m/s [7][8] | 2490 px/s = 2.80 m/s | – |
| prędkość kulki po uderzeniu z 75% długości (kulka leży na flipperze) | anegdotycznie do 6–7,6 m/s [7][8] | 2668 px/s = 3.00 m/s | – |
| prędkość kulki po uderzeniu z 90% długości (kulka leży na flipperze) | anegdotycznie do 6–7,6 m/s [7][8] | 2524 px/s = 2.84 m/s | – |
| prędkość po uderzeniu kulki nadlatującej 1,1 m/s (75% długości) | anegdotycznie do 6–7,6 m/s [7][8] | 2638 px/s = 2.97 m/s | – |
| martwa kulka na opuszczonym flipperze | stacza się po flipperze i spada środkiem | lewy 0.82 s, prawy 0.82 s, środek 0.20 s | spada |
| wolna szczelina między opuszczonymi końcami | 1,3–1,5 średnicy kulki (wymaganie zadania J) | 35.2 px (kulka 24 px) | kulka przechodzi |
| inlane → opuszczony flipper (oba boki, 14/18/22 px od prowadnicy) | kulka przechodzi bez podskoku, jeden styk | podskok 0,7–0,9 px, 1 styk, 0,33–0,39 m/s na złączu | gładko |
| kulka od nasady do końca opuszczonego flippera | toczy się bez odrywania | podskok 0,4 px, 1 styk | gładko |
| kulka spada na podniesiony flipper (50% długości), 0,23 / 0,34 / 0,51 / 0,68 m/s | patrz „Cradle” niżej | spoczynek po 0,67 / 0,92 / 1,50 / 1,50 s; najwyższe odbicie 5 / 15 / 40 / 76 px | pomiar, bez progu |
| kąt strzału wzdłuż flippera (cradle, puszczenie, strzał po 0–1 s), oba boki | im bliżej końca, tym bardziej w poprzek stołu; kąt maleje płynnie | 19 strzałów; s 0,25: 90°, s 0,55: 80°, s 0,94: 52°; 1859–2727 px/s | płynnie |
| żaden strzał z flippera nie dochodzi do limitu prędkości świata | limit nie może decydować o strzale | najszybszy 2727 px/s przy limicie 4500 | ok |

Wnioski:
- Grawitacja, czas staczania i odbicia zgadzają się z fizyką: stosunek wysokości odbicia h₁/h₀ to e², tak jak dla prawdziwego zderzenia.
- **Flipper jest jedyną wielkością bez twardych danych.** Nie znalazłem pomiaru czasu ruchu ani prędkości końca flippera.
  Jedyne liczby to anegdotyczne prędkości maksymalne kulki, 6–7,6 m/s [7][8]; nasz strzał daje 2,6–3,4 m/s.
  Szybszy flipper (silnik 56 rad/s, moment 600) daje ruch w 29 ms i kulkę 4,7–5,2 m/s.
  Nie zmieniłem go, bo nie ma pomiaru, do którego można by go dopasować, a szybszy flipper zmienia tory strzałów na każdym piętrze.
  To decyzja dla właściciela.

## Limit prędkości i celowanie (uwaga 33)

Objaw: kulka złapana na podniesionym flipperze, flipper opuszczony, strzał, gdy kulka stoczy się w wybrane miejsce – a kierunek nie zależał od miejsca tak, jak na prawdziwym stole.
Tarcie nie było przyczyną: kulka stacza się po opuszczonym flipperze z 0,36 m/s² (prawdziwy stół ok. 0,39), od nasady do końca w 0,48 s.

Przyczyną był limit prędkości świata 1800 px/s (commit 0d58395, „żeby ściśnięta kulka nie wyleciała”).
Prawie każdy strzał z flippera (od 25% do 97% długości) chciał być szybszy, więc wszystkie miały ok. 1780 px/s, a solver przycinał prędkość w środku kontaktu i psuł też kierunek.
Kąt w zależności od miejsca na flipperze miał garb: 90° przy nasadzie, **104°** w połowie, potem 53° przy końcu; w 65% długości kierunek odbiegał o 21°.
Bez limitu kąt maleje płynnie 90° → 52°, a prędkość rośnie ku końcowi (1860–2730 px/s), tak jak na prawdziwym flipperze.

Szukanie „wystrzelenia” bez limitu: 4000 losowych sytuacji przy flipperze (kulka ściśnięta przy nasadzie, przy słupku ratunkowym, nadlatująca w trakcie ruchu): najwięcej 3783 px/s (p99 ok. 3550), żadna kulka nie przeszła przez ścianę.
Nowy limit 4500 px/s jest powyżej tego i poniżej najszybszej kulki prawdziwego stołu, więc działa tylko jako bezpiecznik.
PhysicsCheck pilnuje obu rzeczy: płynnego kąta wzdłuż flippera i tego, że żaden strzał nie dochodzi do limitu (z limitem 1800 test daje „SKACZE”).

Wpływ na stół (ShotTest, kopnięcia 2000/2250/2500 px/s, które wcześniej po cichu ścinało do 1800):
- wejścia na schody rosną na 9 z 10 pięter (suma 47 → 82 na ok. 2000 strzałów),
- trafienia w cele zmieniają się o kilka punktów procentowych w obie strony, żaden wymagany cel nie przestał być osiągalny (kubek na piętrze 3 zaczął być),
- przelotów przez ścianę nie ma; „escaped” w ShotTest to kulki poniżej dołu pola obok czujnika odpływu, było ich tyle samo przed zmianą.

Szybsza kulka częściej dolatywała w szparę między końcem obracanego czajnika (piętro 3, oś x 160, długość 50) a wewnętrzną ścianą toru wejściowego (x 210): szpara 25 px przy kulce 24 px, kulka klinowała się i pchała łopatkę wzdłuż promienia, bez momentu.
Oś przesunięta na x 150 (szpara 35 px); PlayBot: 3 zablokowane kulki na 20 gier → 0.

Zostaje świadomie:
- Flipper reaguje na przycisk w tikach 1/60 s; w najczulszym miejscu flippera kąt zmienia się ok. 0,3° na ms, więc krok ok. 5°. Usunięcie tego wymaga wejścia ze znacznikiem czasu.
- Złapanie kulki z inlane na podniesionym flipperze trwa 2–3 s i 3 podskoki; model toczenia po polu skrócił to tylko o ok. 20%, więc nie wszedł.

## Mieszanie materiałów

Box2D domyślnie liczy odbicie pary jako **max** z dwóch wartości, a tarcie jako pierwiastek z iloczynu.
Kulka miała odbicie 0,5, więc każda ściana i każdy flipper odbijały co najmniej z e = 0,5 – stąd „za bardzo się odbija”.

Teraz świat ma `materialMixing: World.ProductMixing`: odbicie i tarcie pary to **iloczyn**.
Kulka ma 1,0/1,0, więc dla każdej pary decyduje sama powierzchnia, a liczby z tabeli są tym, co gracz czuje.
Test `tst_worldmaterials` w ctest pilnuje, że oba tryby działają.

## Skąd brały się nierówne przyspieszenia

1. **Mieszanie „max”** – kulka odbijała się od wszystkiego prawie bez strat.
2. **Kickery oparte na odbiciu > 1** – procy i bumpery mnożyły prędkość wejściową.
   Szybka kulka wylatywała bardzo szybko, wolna prawie wcale, a poniżej progu odbicia (1 m/s) kickery nie działały w ogóle.
   Teraz dokładają prędkość do stałego minimum w kierunku normalnej (`Kit.kickOut`), jak prawdziwa cewka.
3. **Za duża grawitacja** – kulka nabierała prędkości 1,6× szybciej niż na prawdziwym stole.
4. **Krok na tik timera** – czas gry zależał od obciążenia; teraz krok idzie za zegarem.

Zostały celowe źródła prędkości, które gracz zna:
- Kickback (`Kickback.power`, domyślnie 900 px/s, stała prędkość wylotu – tak jak w prawdziwym),
- popchnięcie kulki stojącej 5 s (`BallManager`, ratunek przed zablokowaniem),
- szturchnięcie stołu (`nudgePower` 220 px/s co 0,8 s).

## Flipper działa zero-jedynkowo – i to jest poprawne

Prawdziwy flipper też ma tylko „wciśnięty / puszczony”: cewka dostaje pełne napięcie, potem przechodzi na podtrzymanie.
Kontrola gracza to nie siła, tylko **czas**:
- **moment uderzenia** – kulka trafiona bliżej osi leci wolniej i bardziej w bok, bliżej końca – szybciej i bardziej w górę,
- **tap pass** – krótkie stuknięcie przerzuca kulkę na drugi flipper,
- **cradle** – przytrzymanie flippera w górze łapie kulkę i ją zatrzymuje,
- **post pass / dead flip** – puszczenie kulki na opuszczony flipper wytraca prędkość.

## Dolne pole po poszerzeniu do 500

Proporcje liczone w średnicach kulki (24 px):
- pole ma 500 px = 20,8 kulki; standardowe pole w Visual Pinball ma 952 jednostki VPX = 514 mm = 19 kulek (kulka VPX ma promień 25 jednostek),
- flipper ma 88 px = 3,7 kulki, osie flipperów są w ±92 px, czyli 7,7 kulki od siebie,
- wolna szczelina między opuszczonymi końcami ma 35,2 px = 1,47 kulki (przy flipperze 84 px było 41,8 px = 1,7 kulki).

Flippery są już większe od typowych, więc ich nie wydłużyłem: osie przesunąłem z ±88 na ±92 i szczelina urosła z 1,4 do 1,7 kulki.
Wartość 1,5–2 kulki pochodzi z zadania; nie znalazłem pierwotnego źródła dla szerokości szczeliny.
Później (zadanie J, „kulka za bardzo się odbija”) flippery wydłużono z 84 do 88 px, a szczelina zmalała do 1,47 kulki – patrz „Mniej odbicia z flippera”.

### Złącze inlane → flipper

Przed zmianą kulka z inlane przy 18–22 px od prowadnicy podskakiwała na 9,6–10,1 px i stukała flipper do 3 razy.
Przyczyna: koniec prowadnicy stał nad flipperem pod innym kątem niż górna krawędź opuszczonego flippera, więc kulka spadała na gumę zamiast na nią wjechać.
Teraz ostatni prosty odcinek prowadnicy leży na przedłużeniu górnej krawędzi opuszczonego flippera (kąt −39,7°) i kończy się 1 px za punktem styczności z podstawą.
Prowadnica przechodzi w pion łukiem o promieniu 40 px.
Podskok spadł do 0,7–0,9 px przy jednym styku, po obu stronach.
Odbicie gumy flippera zostało bez zmian (0,8).

### Cradle

Test: kulka spada pionowo na podniesiony flipper w połowie jego długości z prędkością 0,23–0,68 m/s.
Oczekiwanie z zadania: spoczynek w zgięciu po ok. 1 s, najwyżej 1–2 małe odbicia.
Wynik: przy 0,23 m/s kulka staje po 1,03 s po jednym odbiciu na 14 px; szybsze kulki odbijają się na 36–63 px i nie stają w ciągu 1,5 s.
Przy 0,51 m/s lewa kulka po odbiciu trafia w procę i wylatuje w pole.

Sprawdzone poprawki, żadna nie spełnia wymagania:
- **Spadek odbicia z prędkością jak w VPX**: e / (1 + falloff·|v| / 18,53), gdzie falloff 1 oznacza połowę odbicia przy 1 m/s [11].
  Obniża odbicie szybkiej kulki, a wolną zostawia prawie bez zmian, więc na wolny spadek na flipper nie działa.
  Box2D i tak nie przekazuje prędkości do mieszania (patrz „Ograniczenia”).
- **Słabsze podtrzymanie na końcu ruchu** (jak EOS torque w VPX): moment 5–200 w ostatnich 6° ruchu nie zmienia odbicia o więcej niż 1 px.
- **Mniejsze odbicie gumy flippera**: nawet e = 0,3 nie zatrzymuje kulki 0,51–0,68 m/s w 1 s, bo samo stoczenie z połowy flippera do zgięcia trwa ok. 0,6 s.
  Do tego zmiana złamałaby zgodność odbicia gumy z pomiarem z tabeli wyżej.

Fizycznie odbicie jest poprawne: kulka 0,68 m/s na gumie e ≈ 0,8 musi odskoczyć.
Prawdziwy cradle łapie kulkę, która wjeżdża na flipper stycznie z inlane lub z odbicia, a nie spada na niego pionowo.
Dlatego PhysicsCheck pokazuje ten pomiar w tabeli, ale nie traktuje go jako błędu.

### Mniej odbicia z flippera (zadanie J)

Skarga właściciela: kulka nadal za bardzo się odbija i trudno ją opanować.
Prawdziwa guma odbija szybką kulkę słabiej niż wolną (e 0,9 → ok. 0,77 [6]; VPX: e / (1 + falloff·|v| / 18,53) [11]).
Box2D nie daje tej zależności bez zmian w solverze, więc guma flippera ma jedną wartość z dołu zakresu: **e 0,5** zamiast 0,8.
Do tego flippery mają 88 px zamiast 84 (szczelina 1,47 kulki zamiast 1,7), a proca kopie tylko ze środka gumki (bez 15% z każdego końca), więc kulka muskająca róg procy nie leci w poprzek stołu.

Porównanie na zamrożonej kopii stołu: GameBot, 120 gier (piętra 1–10, ziarna 7–8, limit łapania 2,5 s):

| | przed | szczelina + proca (e 0,8) | **szczelina + proca + e 0,5** | to samo z e 0,3 | lekki flipper (gęstość 0,9) |
|---|---|---|---|---|---|
| stracone kulki na minutę | 0,735 | 0,559 | **0,574** | 0,783 | 0,893 |
| odpływy środkiem | 96 | 57 | 32 | 65 | 131 |
| odpływy outlane'em (udział) | 41 (13,5%) | 41 (15,4%) | 21 (7,8%) | 25 (7,6%) | 39 (11,6%) |
| wejścia na schody | 113 | 115 | 120 | 120 | 116 |

Kulka z inlane'u na podniesiony flipper (piętro 1) zatrzymuje się teraz przy 0,22–0,77 m/s (199–680 px/s), wcześniej tylko do 0,41 m/s (366 px/s).
Strzał z leżącej kulki prawie się nie zmienia, bo przy strzale decyduje ruch flippera, a nie odbicie gumy.
e 0,3 przesadza: kulka zamiera na flipperze i więcej spada obok niego.
Lekki flipper łapie każdą kulkę, ale przy masie ok. 3,7 kulki (cięższy ma ok. 37) traci siłę przy uderzeniu spadającej kulki, więc odrzucony.

## Powrót ze schodów i boczne tory (uwagi 10 i 15)

**Drut powrotny.** Pas między ścianą boczną a ścianą outlane'u (x −250…−210 pod ramieniem schodów) był martwy.
Teraz leży tam drut (`kit/WireReturn.qml`): dwie szyny od wylotu schodów do inlane'u.
Rysuje je jedno płótno nad resztą dołu pola: szyny z cieniem i poprzeczkami, mosiężne wsporniki na górnych końcach i blaszka na wylocie.
Pod nimi leży drewniany fartuch z mosiężnymi ćwiekami (jak listwy boczne); wypełnia ramię schodów i pas nad outlane'em, a jego krawędź to ściana ramienia narysowana jedną linią.
Ściany ramienia w `StairsLane.qml` są przez to niewidoczne, zostaje tylko ich fizyka.
Kulka, która nie wjechała na schody albo trafiła na zamknięte schody, wraca w dół toru, w czujniku wejścia (prędkość w dół) przełącza się na kategorię kolizji szyn, zjeżdża po drucie nad outlane'em i wypada w inlane nad flipperem.
Czujnik toru (`onEndContact`) i czujnik wylotu przywracają zwykłe kolizje.
Kulka lecąca w górę przez czujnik wejścia drutu nie łapie, więc nadal wjeżdża na schody.
Działa na obu stronach (piętra parzyste są lustrzane); próba na piętrach 1 i 2 przy 0, 500, 800, 1100 i 1400 px/s: wolne kulki jadą drutem do flippera, szybsze wchodzą na schody.

**Ramię outlane'u.** Wewnętrzna ściana nad outlane'em ma teraz garb (x −188 przy y −192, przed podniesieniem pola) zamiast prostej ściany x −210.
Kulka zsuwająca się po ścianie bocznej odbija się od niego do środka zamiast wpaść prosto w outlane.
Skos ramienia schodzi teraz prosto do garbu; wcześniej między nimi był ząbek przy x −210, w którym kulka mieściła się do połowy, a na ekranie wyglądało to jak piła.
Pierwsza wersja z garbem skierowanym w dół (x −182) kierowała poziome strzały w outlane (ShotMap 15 → 24 kulek do outlane'u) i została odrzucona.

**Czubek lejka schodów.** Pierwszy punkt wewnętrznej ściany toru schodów przesunięto z (−172, −50) na (−155,4, −38), prostopadle do toru strzału 61° w stronę pola.
Strzały 61–62° ocierały się o czubek po stronie pola; skrócenie albo obniżenie czubka nie pomagało (83 i 68 wejść), przesunięcie w bok tak.

**Prowadnice toru schodów.** Ściany toru schodów mają tarcie 0,02 (`laneGuideFriction`, gładka stalowa prowadnica) zamiast 0,2 drewnianej ściany.
Świat miesza tarcie jako iloczyn (kulka 1,0 · ściana), więc przy 0,2 każde skośne odbicie w torze zabierało kulce 100–200 px/s prędkości w górę i większość wejść umierała w połowie toru.
Czujnik wejścia leży poziomo w poprzek toru przy y 363, tuż pod symbolem schodów; wcześniej był pochylony przy y 429 i kula, która dojechała pod otwór (y ≈ 411), spadała 5 px przed nim.
ShotTest, wejście na schody (piętra 1–9): wcześniej 0–2,3% strzałów (4 piętra poniżej progu), teraz 3,1–5,6%.

Pomiary (przed → po):

| | przed | po |
|---|---|---|
| wejścia na schody, ShotMap, 10 pięter | 81 | 108 |
| ShotMap: kulki w stronę outlane'u | 16 | 15 |
| strzały w ścianę boczną po stronie schodów, które kończą w outlane (siatka / blisko / ślizg) | 6/30, 8/36, 3/24 | 0/30, 0/36, 0/24 |
| GameBot, ziarna 7–8, 6 gier na piętro, wszystkie piętra: odpływy outlane'em | 339 z 986 (34%) | 182 z 957 (19%) |
| w tym z jednym odbiciem od ściany bocznej | 25 | 7 |
| odpływy przy flipperze | 333 | 468 |

Kulki, które wcześniej wpadały w outlane, trafiają teraz do flippera; bot ich nie łapie, stąd więcej odpływów przy flipperze.
Słupek na rozwidleniu inlane/outlane (−176, −225) został bez zmian: kulka trafia go od strony outlane'u, kiedy już tam leci.

## Porównanie rozgrywki przed i po

GameBot, ziarna 1–5. „Przed” to HEAD, „po” to HEAD z samą zmianą fizyki (stary stół, przed poszerzeniem do 500).
Kolumna „po, wersja 1” to pierwsza wersja stałych (ściana 0,3, guma 0,7, flipper 0,55), „po” to stałe z tabeli wyżej (0,4 / 0,8 / 0,8).
Mediany, a odpływy jako suma z 5 gier:

| | przed | po, wersja 1 | po |
|---|---|---|---|
| długość gry | 83 s | 122 s | 133 s |
| życie kulki | 25 s | 31 s | 58 s |
| nagrody na minutę | 7,8 | 6,5 | 5,4 |
| najdłuższa przerwa bez nagrody | 28 s | 40 s | 42 s |
| parter zapalony | 3 z 5 (po 70 s) | 4 z 5 (po 62 s) | 5 z 5 (po 39 s) |
| odpływy środkiem | 8 | 0 | 6 |
| odpływy bocznymi torami | 2 | 11 | 13 |
| odpływy przy flipperze | 7 | 6 | 5 |
| strażnicy (sentinels) FAIL | 0 | 0 | 0 |

Wnioski:
- kulka żyje dwa razy dłużej, a parter zapala się szybciej i w każdej grze – mniej przypadkowych odbić, więcej kontroli,
- w dwóch grach (ziarna 3 i 5) bot dograł do limitu 300 s: kulka wielokrotnie wchodzi na piętro 2, odpływa i spada na parter bez utraty kulki; przerwa ok. 125 s bez nagrody to brak nagród na piętrze 2, nie zablokowana kulka (najdłuższa przerwa bez żadnego zdarzenia 31,5 s),
- odpływów bocznymi torami jest teraz najwięcej (13 z 24); przyczyny nie sprawdziłem – do obejrzenia w nagraniach (tmp/review/phys-after2-s*), raczej geometria wejść torów niż stałe,
- mniej nagród na minutę wynika z dłuższych gier na piętrze 2, gdzie bot słabo trafia.

## Ograniczenia

- Box2D nie przekazuje prędkości do funkcji mieszania, więc **odbicie zależne od prędkości** (prawdziwa guma odbija wolną kulkę lepiej niż szybką [6], stal podobnie [5]) nie jest możliwe bez zmiany solvera. Używamy jednej wartości; dla gumy flippera jest to dolna granica zakresu (0,5), bo o odbiciu decydują głównie szybkie uderzenia.
- Symulacja jest płaska, widziana z góry: kulka w Box2D jest krążkiem i nie toczy się po stole.
  Dlatego toczenie wchodzi przez grawitację 5/7·g·sin θ, a obrót krążka w Box2D to tylko obrót wokół osi pionowej.
- Opór toczenia pominięty: nie znalazłem pomiaru dla stalowej kulki na lakierowanym drewnie (norma ASTM G194 [10] opisuje metodę, nie podaje wartości dla tej pary).

## Jak sprawdzić

```
env QT_QPA_PLATFORM=offscreen QML_XHR_ALLOW_FILE_WRITE=1 LIGHTHOUSE_ROOT=src/qml/tools/PhysicsCheck.qml LIGHTHOUSE_ARGS=out=tmp/physics.md build-desktop/src/box2d_app
```

Kończy się `ALL OK` (kod 0) albo listą `FAIL` (kod 1) i zapisuje tabelę pomiarów do `out`.
Argumenty `flip=` i `torque=` pozwalają zmierzyć inny flipper bez zmiany gry.

## Źródła

1. Kulka 1 1/16" (27 mm), 80 g: <https://www.flippers.be/basics/101_pinballs.html>
2. Nachylenie stołu 6,5–7° (forum hobbystów): <https://pinballnirvana.com/forums/threads/smoke-ideas-and-concept-for-physics.20961>
3. Toczenie pełnej kuli po równi, a = g·sin θ / (1 + I/(m r²)) = 5/7·g·sin θ dla I = 2/5·m·r²: podręcznik, np. Halliday, Resnick, Walker, *Podstawy fizyki*, rozdział o toczeniu.
4. Zestawienie współczynników restytucji (stalowa kulka ≈ 0,6): <https://hypertextbook.com/facts/2006/restitution.shtml>
5. Ciornei, pomiar stalowej kulki na stalowym pryzmacie, e ≈ 0,40–0,44 zależnie od prędkości (2014): <https://www.imt.uoradea.ro/auo.fmte/files-2014-v3/Ciornei>
6. nFozzy, przewodnik fizyki dla Visual Pinball (VPUniverse): elastyczność gum 0,765–0,9 malejąca z prędkością, dopasowana do prawdziwych maszyn; surowe pomiary nie są opublikowane: <https://vpuniverse.com/applications/core/interface/file/attachment.php?id=10356&key=e903ae43ca8576c47d29f045049684f6>
7. „Maximum ball speed?”, Tilt Forums – szacunek ok. 17 mph (7,6 m/s), anegdotyczny: <https://tiltforums.com/t/maximum-ball-speed/2334>
8. „Pinball physics”, blog Voxagon – ok. 6 m/s: <https://blog.voxagon.se/2016/02/25/pinball-physics.html>
9. Irimescu, restytucja stalowej kulki na stalowej płycie zależna od prędkości: <https://www.imt.uoradea.ro/auo.fmte/files-2010-v3/MANAGEMENT/Irimescu>
10. ASTM G194, pomiar oporu toczenia kulek: <https://store.astm.org/g0194-08.html>
11. Visual Pinball, kod zderzeń (`src/physics/collide.h`, elasticity falloff): <https://github.com/vpinball/vpinball>
