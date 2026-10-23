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
| Guma flippera | ta sama guma co pierścienie, e maleje z prędkością [6] | 0,05, ale przy „max” **0,5**; potem 0,8 | **e 0,5**, tarcie 0,8 | dolna granica gumy przy szybkim uderzeniu, zamiast odbicia zależnego od prędkości (patrz „Mniej odbicia z flippera”); flipper oparty o ogranicznik albo trzymany na końcu ruchu nie ustępuje, więc zmierzone odbicie to 0,50 (patrz „Odbicie od flippera”) |
| Masa flippera | łopatka 27 g, guma 7,5 g [12], rdzeń cewki z łącznikiem 30–50 g [13] na ramieniu ok. 16 mm; I ≈ 4,9·10⁻⁵ kg·m², czyli I / (m_kulki·L²) ≈ 0,09 | gęstość 9, I / (m_kulki·L²) = 9,1 (100× za ciężki) | **gęstość 0,09** | ten sam stosunek bezwładności flippera do kulki co na prawdziwym stole; patrz „Prawdziwe masy” |
| Siła cewki flippera | ruch bez kulki ok. 20 ms [14]; impuls mocy 36–40 ms, potem podtrzymanie 8–12% PWM [15] | silnik 15 rad/s, moment 200 (ruch 52 ms) | **moment 10** (cel 200 rad/s, czyli praktycznie stały moment), ruch 21 ms | jedna wartość pasuje do dwóch niezależnych pomiarów: czasu ruchu i prędkości kulki |
| Podtrzymanie (EOS) | po dojściu do końca EOS odcina uzwojenie mocy; kulka, która zepchnie flipper, zamyka EOS i moc wraca („foldback”) [15] | stały moment przez cały czas | flipper na końcu ruchu (0,02 rad od ogranicznika) staje się **ciałem kinematycznym** Box2D, aż gracz go puści; wcześniej moment 30 i foldback 40 | prawdziwy trzymany flipper przy domkniętej szczelinie magnetycznej prawie nie ustępuje; z momentem 30 szybka kulka spychała go średnio o 1,7°, najwięcej o 10°, i zabierała odbicie; teraz 0° |
| Sztywność ogranicznika przegubu | stalowy ogranicznik z gumową podkładką, tuleja, opór cewki | domyślna Box2D 60 Hz | **120 Hz** (`constraintHertz` w `RevoluteJoint`) | przy 60 Hz trzymany flipper wchodził 13° za ogranicznik; przy 240–480 Hz nie wchodzi, ale kulka z inlane'u odbija się od twardego flippera i odlatuje; 120 Hz: 3° i czyste łapanie |
| Sprężyna powrotna | słaba sprężyna, opadanie pod własnym ciężarem | silnik −15 rad/s z momentem 200 | **moment 1,5**, −15 rad/s | lekki flipper z pełnym momentem przy opuszczaniu przechodził przez miękki ogranicznik przegubu i szczelina rosła do 41 px |
| Bumper (plastik) | aktywny kop cewki | odbicie bierne × 1,3 (miękki × 0,8) | odbicie 0,5 + **kop min. 950 px/s** (miękki 620; wcześniej 1300 i 850) od środka bumpera | cewka nadaje stałą prędkość, niezależną od prędkości wejścia; kop w tej samej proporcji do strzału z flippera co przed zmianą mas |
| Proca (slingshot) | aktywny kop cewki | odbicie bierne × 1,4 | **kop min. 950 px/s** (wcześniej 1300) tylko ze środka gumki od strony pola (bez 15% z każdego końca), w kierunku normalnej | boki proc to zwykła guma; prawdziwa cewka nie zadziała, gdy kulka muśnie róg gumki |
| Kulka uwięziona | stal o stal | 0,4, ale przy mieszaniu „max” z kulką **0,5** | 0,9 | kulka uderza kulkę: zderzenie prawie sprężyste dwóch hartowanych kul |
| Kształt flippera | okrągła oś, zwężony koniec, gumowy pierścień | prostokąt 84×14 | podstawa r 11,9 px, koniec r 5,95 px, zaokrąglony obrys | ta sama oś i długość |
| Limit prędkości kulki | brak; zmierzone strzały z flippera zwykle poniżej 1,8 m/s, w górę stołu do 2,2 m/s [7] | 1800 px/s ≈ 2,0 m/s | **4500 px/s ≈ 5,1 m/s** | daleko powyżej wszystkiego, co dają flipper i kickery (najwięcej 2255 px/s w 3000 losowych sytuacjach), więc to tylko bezpiecznik; patrz „Limit prędkości i celowanie” |
| Krok symulacji | ciągły czas | 1 krok na tik timera (gra zwalniała pod obciążeniem) | tik 1/60 s doganiany zegarem (max 4 tiki), w nim **8 kroków Box2D po 1/480 s** (wcześniej 4 po 1/240) | lekki flipper przesuwa koniec o ok. 30 px na krok 1/240 s i przechodził przez kulkę (9 na 196 prób); przy 1/480 s: 0 |

Usunięte bez zastępstwa: nieużywane stałe `woodRestitution`, `metalRestitution`, `targetRestitution`.

## Pomiar silnika (PhysicsCheck)

Narzędzie stawia prawdziwe komponenty gry (`Ball`, `Wall`, `RubberPost`, `Flipper`) w osobnych światach z tymi samymi stałymi co gra i mierzy.
Przeliczenie: 1 px = 1,125 mm.
Kolumna „Prawdziwy stół” pochodzi ze źródeł; „–” oznacza brak danych.

| Wielkość | Prawdziwy stół | Zmierzone w silniku | Wynik |
|---|---|---|---|
| przyspieszenie wzdłuż stołu | toczenie 5/7·g·sin θ [3], θ = 6,5–7° [2]: 0.793–0.854 m/s² (ślizg 7°: 1.196) | 0.855 m/s² | toczenie 7° |
| czas staczania 0.861 m (góra pola → flippery) | toczenie 7°: 1.42 s, 6,5°: 1.47 s; ślizg 7°: 1.20 s | 1.42 s | zgodne (< 3%) |
| odbicie: ściana (prowadnica stalowa) | stal o stal e ≈ 0,40–0,44 [5] | e = 0.39, h₁/h₀ = 0.151 (e² = 0.154) | h₁/h₀ = e² |
| odbicie: gumka (słupek) | guma e ≈ 0,77–0,9, maleje z prędkością [6] | e = 0.80, h₁/h₀ = 0.629 (e² = 0.633) | h₁/h₀ = e² |
| odbicie: guma flippera | flipper oparty o ogranicznik nie ustępuje, odbija guma | e = 0.50, h₁/h₀ = 0.242 (e² = 0.254) | h₁/h₀ = e² |
| czas ruchu flippera bez kulki (dół → góra) | ok. 20 ms, nagranie 240 kl./s [14] | 21 ms | zgodne |
| prędkość końca flippera | – | 7730 px/s = 8.70 m/s | – |
| prędkość kulki po uderzeniu z 50% długości (kulka leży na flipperze) | pomiar z wideo: zwykle < 1,8 m/s, w górę stołu do 2,2 m/s [7] | 1906 px/s = 2.14 m/s | zgodne |
| prędkość kulki po uderzeniu z 75% długości (kulka leży na flipperze) | jw. | 1820 px/s = 2.05 m/s | zgodne |
| prędkość kulki po uderzeniu z 90% długości (kulka leży na flipperze) | jw. | 1572 px/s = 1.77 m/s | zgodne |
| prędkość po uderzeniu kulki nadlatującej 1,1 m/s (75% długości) | jw. | 1255 px/s = 1.41 m/s | zgodne |
| martwa kulka na opuszczonym flipperze | stacza się po flipperze i spada środkiem | lewy 0.84 s, prawy 0.84 s, środek 0.20 s | spada |
| wolna szczelina między opuszczonymi końcami | 1,3–1,5 średnicy kulki (wymaganie zadania J) | 34.0 px (kulka 24 px) | kulka przechodzi |
| inlane → opuszczony flipper (oba boki, 14/18/22 px od prowadnicy) | kulka przechodzi bez podskoku, jeden styk | podskok 0,0 px, 1 styk, 0,35–0,43 m/s na złączu | gładko |
| kulka od nasady do końca opuszczonego flippera | toczy się bez odrywania | podskok 0,4 px, 1 styk | gładko |
| kulka spada na podniesiony flipper (50% długości), 0,23 / 0,34 / 0,51 / 0,68 m/s | odbija się raz–dwa od gumy, potem toczy do zgięcia i staje w ciągu 2 s | spoczynek po 0,77 / 1,10 / 1,82 / 2,00 s; 1 / 1 / 2 / 2 odbicia, najwyżej 6 / 17 / 41 / 48 px | łapie |
| kąt strzału wzdłuż flippera (cradle, puszczenie, strzał po 0–1 s), oba boki | im bliżej końca, tym bardziej w poprzek stołu; kąt maleje płynnie | 19 strzałów; s 0,25: 87°, s 0,55: 81°, s 0,94: 46°; 1073–1874 px/s | płynnie |
| żaden strzał z flippera nie dochodzi do limitu prędkości świata | limit nie może decydować o strzale | najszybszy 1874 px/s przy limicie 4500 | ok |

Wnioski:
- Grawitacja, czas staczania i odbicia zgadzają się z fizyką: stosunek wysokości odbicia h₁/h₀ to e², tak jak dla prawdziwego zderzenia.
- Flipper ma teraz prawdziwą masę względem kulki i siłę dobraną do czasu ruchu 20 ms [14].
  Ta sama siła, bez żadnego limitu, daje kulkę 1,8–2,1 m/s, czyli tyle, ile zmierzono na wideo [7].
  Najszybciej leci kulka trafiona w połowie flippera, przy końcu wolniej i bardziej w poprzek.
  Wcześniejsze „6–7,6 m/s” [7][8] to były szacunki, nie pomiary.

## Limit prędkości i celowanie (uwaga 33)

Objaw: kulka złapana na podniesionym flipperze, flipper opuszczony, strzał, gdy kulka stoczy się w wybrane miejsce – a kierunek nie zależał od miejsca tak, jak na prawdziwym stole.
Tarcie nie było przyczyną: kulka stacza się po opuszczonym flipperze z 0,36 m/s² (prawdziwy stół ok. 0,39), od nasady do końca w 0,48 s.

Przyczyną był limit prędkości świata 1800 px/s (commit 0d58395, „żeby ściśnięta kulka nie wyleciała”).
Prawie każdy strzał z flippera (od 25% do 97% długości) chciał być szybszy, więc wszystkie miały ok. 1780 px/s, a solver przycinał prędkość w środku kontaktu i psuł też kierunek.
Kąt w zależności od miejsca na flipperze miał garb: 90° przy nasadzie, **104°** w połowie, potem 53° przy końcu; w 65% długości kierunek odbiegał o 21°.
Bez limitu kąt maleje płynnie 90° → 52°, a prędkość rośnie ku końcowi (1860–2730 px/s), tak jak na prawdziwym flipperze.

Szukanie „wystrzelenia” bez limitu: 4000 losowych sytuacji przy flipperze (kulka ściśnięta przy nasadzie, przy słupku ratunkowym, nadlatująca w trakcie ruchu): najwięcej 3783 px/s (p99 ok. 3550), żadna kulka nie przeszła przez ścianę.
Nowy limit 4500 px/s jest powyżej tego, więc działa tylko jako bezpiecznik (po zmianie mas flippera najszybsza kulka ma 2255 px/s, patrz „Prawdziwe masy”).
PhysicsCheck pilnuje obu rzeczy: płynnego kąta wzdłuż flippera i tego, że żaden strzał nie dochodzi do limitu (z limitem 1800 test daje „SKACZE”).

Wpływ na stół (ShotTest, kopnięcia 2000/2250/2500 px/s, które wcześniej po cichu ścinało do 1800):
- wejścia na schody rosną na 9 z 10 pięter (suma 47 → 82 na ok. 2000 strzałów),
- trafienia w cele zmieniają się o kilka punktów procentowych w obie strony, żaden wymagany cel nie przestał być osiągalny (kubek na piętrze 3 zaczął być),
- przelotów przez ścianę nie ma; „escaped” w ShotTest to kulki poniżej dołu pola obok czujnika odpływu, było ich tyle samo przed zmianą.

Szybsza kulka częściej dolatywała w szparę między końcem obracanego czajnika (piętro 3, oś x 160, długość 50) a wewnętrzną ścianą toru wejściowego (x 210): szpara 25 px przy kulce 24 px, kulka klinowała się i pchała łopatkę wzdłuż promienia, bez momentu.
Oś przesunięta na x 150 (szpara 35 px); PlayBot: 3 zablokowane kulki na 20 gier → 0.

Zostaje świadomie:
- Flipper reaguje na przycisk w tikach 1/60 s; w najczulszym miejscu flippera kąt zmienia się ok. 0,3° na ms, więc krok ok. 5°. Usunięcie tego wymaga wejścia ze znacznikiem czasu.
- Złapanie kulki z inlane na podniesionym flipperze trwa 2–3 s; model toczenia po polu skrócił to tylko o ok. 20%, więc nie wszedł. Po zmianie mas flippera zostaje 1 podskok zamiast 3.

## Prawdziwe masy (uwaga 35)

Skarga właściciela po zdjęciu limitu: celowanie lepsze, ale kulka za szybka; sztuczny limit to nie rozwiązanie.
Strzał z flippera miał 2,1–3,1 m/s, a jedyny pomiar z wideo daje zwykle poniżej 1,8 m/s, w górę stołu do 2,2 m/s [7].

**Masy.** W Box2D liczy się tylko stosunek mas, więc kulka zostaje (gęstość 1, masa 0,045 w jednostkach Box2D), a reszta jest dobrana do niej:

| Ciało | Prawdziwe | U nas (w przeliczeniu na kulkę 80 g) |
|---|---|---|
| kulka (też kulka uwięziona) | 80 g [1] | 80 g |
| flipper: łopatka, guma, wałek, korba, rdzeń cewki z łącznikiem | 27 g + 7,5 g [12] + rdzeń 30–50 g [13]; I ≈ 4,9·10⁻⁵ kg·m², I / (m_kulki·L²) ≈ 0,09 | było 9,1 (gęstość 9), jest **0,09** (gęstość 0,09) |
| spinner, bramka, popychacz | – | ok. 25 g, 12 g, 160 g; ten sam rząd co części stołu, bez zmian |

Bezwładność prawdziwego flippera to suma części względem osi: łopatka 17 g zwężająca się na 76 mm, piasta 10 g, guma 7,5 g wzdłuż łopatki, wałek 30 g, korba 30 g na 25 mm i rdzeń z łącznikiem 45 g na ramieniu 16 mm.
Rdzeń cewki jest ciężki, ale siedzi blisko osi, więc dokłada tylko ok. 23% bezwładności.
Przy końcu flippera jego masa efektywna jest mniejsza niż masa kulki, więc kulka wyraźnie hamuje flipper; stary flipper był dla kulki ścianą.

**Siła.** Prawdziwa cewka dostaje pełną moc przez 36–40 ms, a potem przechodzi na podtrzymanie 8–12% [15].
Flipper bez kulki przechodzi cały ruch w ok. 20 ms [14].
Moment 10 (prawie stały, bo cel 200 rad/s jest daleko poza zasięgiem) daje 21 ms bez kulki i jednocześnie 1,8–2,1 m/s z kulką.
To dwa niezależne pomiary, a pasuje do nich jedna wartość.

| moment | ruch bez kulki | strzał z 50 / 75 / 90% długości |
|---|---|---|
| stary flipper (gęstość 9, 15 rad/s, 200) | 52 ms | 2,80 / 3,00 / 2,84 m/s |
| **10** | **21 ms** | **2,12 / 2,04 / 1,76 m/s** |

**Podtrzymanie i powrót** (podtrzymanie momentem i foldback zastąpił potem flipper kinematyczny, patrz „Odbicie od flippera”). Lekki flipper z pełnym momentem przy końcu ruchu wchodził w miękki ogranicznik przegubu Box2D, a opuszczony z momentem 200 opadał poniżej ogranicznika i szczelina rosła z 35 do 41 px.
Dlatego, jak w prawdziwej cewce [15]:
- po dojściu do końca (0,02 rad) flipper trzyma momentem 30,
- kulka, która zepchnie go o 0,12 rad, włącza moment 40 (foldback), aż flipper wróci na koniec,
- puszczony wraca słabą sprężyną (moment 1,5).

Podtrzymanie jest mocniejsze niż średni moment w ruchu, bo siła cewki rośnie, gdy rdzeń domyka szczelinę magnetyczną; podniesiony prawdziwy flipper trudno zepchnąć.
Pierwsza wersja (podtrzymanie 7) przechodziła PhysicsCheck, ale GameBot tracił więcej kulek przy flipperach (22 → 46 odpływów obok flipperów na 15 gier).
Test w AimLab (`mode=slam`: 48 kulek 0,7–2,3 m/s spadających na trzymany flipper w różnych miejscach) pokazał przyczynę: szybka kulka spychała lekki flipper średnio o 13°, najwięcej o 47°, a stary ciężki uginał się o 0,2°.

Drugie pokrętło to sztywność ogranicznika przegubu.
Box2D liczy ją względem masy ciała, więc lekki flipper przy domyślnych 60 Hz wchodzi za ogranicznik o kilka stopni (przy podtrzymaniu 30 aż o 13°).
Twardy ogranicznik (240–480 Hz) usuwa to, ale wtedy kulka z inlane'u odbija się od flippera i odlatuje; miękki działał jak guma i tuleja prawdziwego flippera.
Siatka 4 sztywności × 4 podtrzymania (slam, łapanie z inlane'u przy spadku 0/60/120/200 px, cradle):

| sztywność / podtrzymanie | za ogranicznikiem | spychanie średnio / najwięcej | łapanie z inlane'u | cradle 0,68 m/s |
|---|---|---|---|---|
| 60 Hz / 7 | 3,0° | 13° / 47° | czyste | 10 px |
| 60 Hz / 30 | 12,7° | 2,2° / 8,3° | czyste | 14 px |
| 480 Hz / 7 | 0,05° | 14° / 48° | kulka odlatuje przy 120 i 200 | 35 px, nie staje |
| 480 Hz / 30 | 0,2° | 2,3° / 8,6° | odlatuje przy 120 | 21 px, nie staje |
| **120 Hz / 30** | **3,2°** | **1,7° / 10°** | **czyste (1 podskok, do 13 px)** | **15 px** |

Moment foldbacku między 40 a 80 nie zmienia spychania, a 40 daje najmniejsze odbicie (najwięcej 938 px/s zamiast 1069).

**Krok.** Koniec lekkiego flippera przesuwa się o ok. 30 px na krok 1/240 s, więcej niż margines kolizji Box2D (2 px wyprzedzenia + 5 px marginesu AABB).
W 196 próbach (kulka spadająca na flipper w różnych miejscach, flipper uderza w trakcie) flipper przechodził przez kulkę 9 razy.
Przy 1/480 s: 0 razy, a prędkości strzałów przy 480, 720 i 960 Hz różnią się o niecałe 1,1%, więc 480 Hz wystarcza.
Świat robi teraz 8 kroków Box2D na tik 1/60 s (`Physics.stepsPerTick`) zamiast 4.

**Wynik (PhysicsCheck, AimLab):**

| | stary flipper | prawdziwe masy |
|---|---|---|
| ruch bez kulki | 52 ms | 21 ms (prawdziwy ok. 20 ms) |
| strzał z leżącej kulki | 2,8–3,0 m/s | 1,8–2,1 m/s (prawdziwy zwykle < 1,8, do 2,2 m/s) |
| kąt wzdłuż flippera | 90° → 52°, 1859–2727 px/s | 86° → 46°, 1076–1863 px/s, płynnie, najmocniej w połowie |
| kulka nadlatująca 1,1 m/s | 2,97 m/s | 1,41 m/s |
| spadek na podniesiony flipper | odbicia do 76 px, kulka nie staje w 1,5 s | jedno odbicie do 15 px, spoczynek po 0,60–0,85 s |
| szybka kulka na trzymany flipper | ugina się o 0,2° | średnio 1,7°, najwięcej 10° |
| inlane → podniesiony flipper | 3 podskoki, do 18–33 px | 1 podskok, 7–13 px |
| inlane → opuszczony flipper | podskok 0,7–0,9 px | 0,0 px |
| 3000 losowych sytuacji przy flipperze | najwięcej 3783 px/s, p90 2768 | najwięcej 2255 px/s, p90 1799, żadnych ucieczek |
| 196 uderzeń flippera w kulkę | – | 0 przejść przez kulkę |

**W grze (GameBot, 3 gry na piętrach 1, 2, 3, 5 i 9, ten sam bot i ziarno):**

| | HEAD (limit 4500, ciężki flipper) | prawdziwe masy |
|---|---|---|
| prędkość kulki p50 / p90 / p99 | 385 / 1062 / 2557 px/s | 407 / 1036 / 1734 px/s |
| średnio na kulkę | 26,6 s | 19,4 s |
| odpływy: obok flipperów / środkiem / outlane'y | 22 / 15 / 39 | 39 / 6 / 26 |

Najszybsze kulki zwolniły o jedną trzecią, a zwykła gra prawie się nie zmieniła.
Bot traci kulkę szybciej, głównie obok flipperów.
Prawdopodobna przyczyna (niesprawdzona): lekki flipper hamuje się na kulce, więc spóźniony strzał wychodzi słabszy i niżej, jak na prawdziwym stole, a bot ma czasy i cele dobrane do starego flippera.
Prawdziwą przyczynę pokazał dopiero pomiar odbicia: patrz „Odbicie od flippera”.

## Odbicie od flippera (uwaga 36)

Skargi właściciela po zmianie mas:
- kulka prawie nie odbija się od flippera, więc łatwo ją złapać;
- kulka zsuwająca się z podniesionego flippera dziwnie się odbija, zamiast łagodnie stanąć;
- procy i bumpery są za mocne.

Wymaganie: używać mechanizmów Box2D, a nie pisać własnej fizyki.

**Przyczyna.** Box2D liczy odbicie (restytucję) dla pary ciał w osobnym przejściu solvera.
Lekki dynamiczny flipper ma przy końcu masę efektywną ok. 10× mniejszą od kulki.
Dlatego przejmuje impuls i odskakuje, a sprężysty ogranicznik oddaje energię dopiero wtedy, gdy kulka już odleciała.
Przy gumie 0,5 (a nawet 0,9) kulka odbijała się z e = 0,05–0,12.

Sprawdzone ustawienia Box2D (AimLab, `mode=bounce`, kulka 300–1800 px/s na flipper w trzech miejscach):

| wariant | zmierzone e |
|---|---|
| flipper dynamiczny, guma 0,5 lub 0,9 | 0,05–0,12 |
| tłumienie ogranicznika 0 / 0,1 (120 Hz) | 0,14–0,29 |
| ogranicznik 240 Hz | 0,2–0,42, przy dużej prędkości do 0,69 |
| ogranicznik 60 Hz | 0,07–0,18 |
| **flipper oparty: ciało kinematyczne, guma 0,5** | **0,50 przy każdej prędkości** |
| to samo, guma 0,8 | 0,80 |

**Rozwiązanie.** Prawdziwy flipper oparty o ogranicznik albo trzymany na końcu ruchu (cewka z domkniętą szczeliną) przenosi uderzenie na konstrukcję stołu, więc dla kulki jest nieruchomy.
W Box2D odpowiada temu ciało kinematyczne (`Body.Kinematic`), które ma nieskończoną masę.
Flipper staje się kinematyczny w dwóch przypadkach: kiedy spoczywa na dolnym ograniczniku (do 0,01 rad) albo kiedy jest trzymany na końcu ruchu (do 0,02 rad).
W ruchu jest dynamiczny z prawdziwą masą, więc strzały i celowanie się nie zmieniają (1,8–2,1 m/s i te same kąty).
Moment podtrzymania 30 i foldback 40 przestały być potrzebne i zostały usunięte.
Usunięta jest też własna formuła odbicia z pierwszej próby.

| | prawdziwe masy (2dabf0f) | teraz |
|---|---|---|
| odbicie od gumy flippera (PhysicsCheck) | 0,41 przy ustawionym 0,5; od ruchomej części flippera 0,05–0,12 | 0,50 |
| kulka zsuwa się z podniesionego flippera (z końca / z połowy) | – | jeden podskok 9 / 5 px w zgięciu, potem spoczynek |
| spadek na podniesiony flipper 0,23–0,68 m/s | jedno odbicie do 15 px | 1–2 odbicia do 6–48 px, spoczynek po 0,77–2,0 s |
| szybka kulka na trzymany flipper | spycha go średnio o 1,7°, najwięcej o 10° | 0° |
| 2000 losowych sytuacji przy flipperze | najwięcej 2255 px/s | najwięcej 2266 px/s, żadnych ucieczek |

Sprawdzone i odrzucone:
- **Próg odbicia świata** (`b2World_SetRestitutionThreshold`, domyślnie 1 m/s = 100 px/s, sprawdzone 250 i 400 px/s).
  Zsuwanie się nie zmienia, a łapanie spadającej kulki jest gorsze, bo próg działa na wszystkie ściany stołu.
- **Guma 0,8.** Przy łapaniu kulka podskakuje na 54–92 px, więc zostaje 0,5.

**Wrapper.** Box2D v3 nie umie wyłączyć ani włączyć ciała kinematycznego połączonego przegubem z ciałem statycznym.
Kończy się to asercją w `b2Body_Disable` i w `b2LinkJoint`.
Piętra wyłączają swoje ciała, kiedy kulka je opuszcza.
Dlatego `QB2Body` na czas wyłączenia albo włączenia robi takie ciała dynamicznymi, a potem przywraca im typ.
Pilnuje tego test `tst_worldevents`; bez poprawki test kończy się tą samą asercją.

**Procy i bumpery.** Kop cewki ustawia prędkość kulki, więc nie zależy od jej masy.
Po zmianie flippera strzał spadł z ok. 2,9 do ok. 2,0 m/s, a kop został 1300 px/s (1,46 m/s).
Procy i bumpery stały się więc względnie ok. 40% mocniejsze.
Kop jest zmniejszony w tej samej proporcji: 950 px/s (1,07 m/s), miękki bumper 620 zamiast 850.
Pomiaru prędkości kulki wylatującej z procy albo z bumpera nie znalazłem; wątek [7] podaje tylko prędkości strzałów z flippera.

**Masa kulki** się zgadza: 80 g [1].
Box2D liczy tylko stosunki mas, a flipper ma prawdziwy stosunek bezwładności do kulki.
Cięższa kulka zrobiłaby flipper względnie słabszym (wolniejsze strzały) i nie zmieniłaby kopów, bo kopy ustawiają prędkość.

**W grze (GameBot, 3 gry na każdym z pięter 1–10, ten sam bot i ziarno):**

| | HEAD sprzed prawdziwych mas | prawdziwe masy (2dabf0f) | teraz |
|---|---|---|---|
| średnio na kulkę, piętra 1, 2, 3, 5, 9 | 26,7 s | 19,5 s | 29,4 s |
| średnio na kulkę, piętra 1–10 | – | – | 27,8 s (22,6–41,8 s) |
| prędkość kulki p50 / p90 / p99 | 385 / 1062 / 2557 px/s | 407 / 1036 / 1734 px/s | 355 / 938 / 1722 px/s |
| odpływy obok flipperów | 29% | 55% | 35% |
| asercje Box2D i błędy QML | – | – | 0 |

ShotTest (strzały z cradle na wszystkich piętrach) daje to samo co przy prawdziwych masach: trafienia w cele różnią się o 1–2 strzały.
Wejść na schody jest 45 zamiast 53 na ok. 2000 strzałów.
CoreCheck, ElementCheck, EntryCheck, JourneyCheck, PhysicsCheck i ctest przechodzą.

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
- **Spadek odbicia z prędkością**: e maleje wraz z prędkością uderzenia, tak jak w gumie [6].
  Obniża odbicie szybkiej kulki, a wolną zostawia prawie bez zmian, więc na wolny spadek na flipper nie działa.
  Box2D i tak nie przekazuje prędkości do mieszania (patrz „Ograniczenia”).
- **Słabsze podtrzymanie na końcu ruchu**: moment 5–200 w ostatnich 6° ruchu nie zmienia odbicia o więcej niż 1 px.
- **Mniejsze odbicie gumy flippera**: nawet e = 0,3 nie zatrzymuje kulki 0,51–0,68 m/s w 1 s, bo samo stoczenie z połowy flippera do zgięcia trwa ok. 0,6 s.
  Do tego zmiana złamałaby zgodność odbicia gumy z pomiarem z tabeli wyżej.

Fizycznie odbicie jest poprawne: kulka 0,68 m/s na gumie e ≈ 0,8 musi odskoczyć.
Prawdziwy cradle łapie kulkę, która wjeżdża na flipper stycznie z inlane lub z odbicia, a nie spada na niego pionowo.
Dlatego PhysicsCheck pokazuje ten pomiar w tabeli, ale nie traktuje go jako błędu.

Rozwiązanie przyszło z innej strony: flipper był 100× za ciężki względem kulki.
Lekki flipper na sprężystym ograniczniku ugina się pod spadającą kulką i zabiera jej energię, więc teraz kulka 0,23–0,68 m/s staje po 0,60–0,85 s po jednym odbiciu na najwyżej 15 px (patrz „Prawdziwe masy”).

### Mniej odbicia z flippera (zadanie J)

Skarga właściciela: kulka nadal za bardzo się odbija i trudno ją opanować.
Prawdziwa guma odbija szybką kulkę słabiej niż wolną (e 0,9 → ok. 0,77 [6]).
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
Wtedy flipper miał ten sam moment co ciężki i żadnego podtrzymania; z siłą dobraną do 20 ms i podtrzymaniem EOS prawdziwa masa działa (patrz „Prawdziwe masy”).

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
Argumenty `flip=`, `torque=`, `density=` i `jointhz=` pozwalają zmierzyć inny flipper bez zmiany gry.

## Źródła

1. Kulka 1 1/16" (27 mm), 80 g: <https://www.flippers.be/basics/101_pinballs.html>
2. Nachylenie stołu 6,5–7° (forum hobbystów): <https://pinballnirvana.com/forums/threads/smoke-ideas-and-concept-for-physics.20961>
3. Toczenie pełnej kuli po równi, a = g·sin θ / (1 + I/(m r²)) = 5/7·g·sin θ dla I = 2/5·m·r²: podręcznik, np. Halliday, Resnick, Walker, *Podstawy fizyki*, rozdział o toczeniu.
4. Zestawienie współczynników restytucji (stalowa kulka ≈ 0,6): <https://hypertextbook.com/facts/2006/restitution.shtml>
5. Ciornei, pomiar stalowej kulki na stalowym pryzmacie, e ≈ 0,40–0,44 zależnie od prędkości (2014): <https://www.imt.uoradea.ro/auo.fmte/files-2014-v3/Ciornei>
6. nFozzy, przewodnik fizyki dla Visual Pinball (VPUniverse): elastyczność gum 0,765–0,9 malejąca z prędkością, dopasowana do prawdziwych maszyn; surowe pomiary nie są opublikowane: <https://vpuniverse.com/applications/core/interface/file/attachment.php?id=10356&key=e903ae43ca8576c47d29f045049684f6>
7. „Maximum ball speed?”, Tilt Forums – jedyny pomiar z nagrania (relwin): większość strzałów poniżej 4 mph (1,8 m/s), strzały w górę stołu do 5 mph (2,2 m/s); 17 mph (7,6 m/s) w tym samym wątku to szacunek: <https://tiltforums.com/t/maximum-ball-speed/2334>
8. „Pinball physics”, blog Voxagon – ok. 6 m/s: <https://blog.voxagon.se/2016/02/25/pinball-physics.html>
9. Irimescu, restytucja stalowej kulki na stalowej płycie zależna od prędkości: <https://www.imt.uoradea.ro/auo.fmte/files-2010-v3/MANAGEMENT/Irimescu>
10. ASTM G194, pomiar oporu toczenia kulek: <https://store.astm.org/g0194-08.html>
11. Usunięte: był to odnośnik do cudzego kodu, a z cudzego kodu nie korzystamy.
12. „Custom Flippers & Removeable Flippers”, Pinside – zważone: łopatka Williams 27 g, Sega 28 g, aluminiowa 48 g, guma ok. 7,5 g: <https://pinside.com/pinball/forum/topic/custom-flippers-removeable-flippers>
13. Rdzeń cewki 02-4219.1, Marco Specialties – 1,37 oz (39 g): <https://www.marcospecialties.com/pinball-parts/02-4219.1>; rdzeń z łącznikiem Williams, Game Room Guys – 0,09 lb (41 g): <https://www.gameroomguys.com/Williams-Plunger-And-Link-New-Style>
14. „Potential Flipper Lag Improvement Idea”, VPForums – nagranie telefonem 240 kl./s: flipper z lat 90. bez kulki przechodzi cały ruch w ok. 20 ms (pojedynczy pomiar hobbysty): <https://www.vpforums.org/index.php?showtopic=36111>
15. MAYA Pinball, „Technical History of the Pinball Flipper, Part 4”: impuls mocy 40 ms (WhiteStar) i ok. 36 ms (SPIKE 2), podtrzymanie ok. 8–12%, EOS i „foldback”: <https://mayapinball.com/papers/flipper-history/part-4-pwm/>
