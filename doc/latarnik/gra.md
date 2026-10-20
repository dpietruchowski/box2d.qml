# Latarnik — projekt gry

Źródło prawdy o rozgrywce. Architektura techniczna: [architektura.md](architektura.md),
zadania i agenci: [zadania.md](zadania.md). Zastępuje [../game-design.md](../game-design.md).

Ten dokument to oryginalny plan gry z poprawkami. Każda zmiana względem oryginału
jest oznaczona **[zmiana]** i ma uzasadnienie w sekcji „Zmiany względem oryginału”.

## Założenia

- Cozy pinball na Androida w pionie. Jeden stół z 10 piętrami latarni, od parteru
  do laterny. Qt/QML + Box2D (wrapper z `lib/`).
- Nastrój: bez presji i bez liczników czasu. Ciepłe dźwięki (drewno, dzwoneczki,
  wiatr), delikatna haptyka, łagodne rozbłyski. Lata 20. XX wieku: nafta,
  mechanizm zegarowy, wczesne radio.
- Styl stołu: jak prawdziwy automat. Na podłodze namalowane symbole, podświetlane
  wkładki, litery, zbijane tabliczki. **[zmiana]** Symbol tego, czym jest
  element, jest namalowany na podłodze **pod** tym elementem (garnek pod
  bumperem, czajnik pod dziurką), patrz „Język wizualny stołu”.
- **[zmiana]** Opowieść prowadzi wyświetlacz DMD nad stołem: zdania, obrazki,
  krótkie animacje. Pod nim wąski pasek stanu: 10 lampek pięter i 7 przedmiotów.
- Sterowanie: stukanie w boki telefonu (akcelerometr), dotyk jako fallback,
  klawiatura na desktopie.
- Viewport pokazuje jedno piętro. Rampa „Schody” otwiera się po spełnieniu
  warunku piętra. Kulka, która spadnie między flipperami, trafia piętro niżej.

## Zasady

### Kulki i zapis

- **[zmiana właścicielki 2026-10-19] Każda wachta od zera.** Jak w klasycznym
  pinballu: nowa wachta (i każde uruchomienie aplikacji) zaczyna noc od pustego
  stołu, bez świateł, przedmiotów i otwartych schodów. Zapisuje się tylko rekord.
- 3 kulki na jedno posiedzenie („wachtę”). Kulkę traci się tylko w piwnicy, pod
  parterem. Po stracie trzeciej DMD mówi „Latarnik przysiada na chwilę…”, a
  dotknięcie zaczyna nową wachtę z trzema kulkami. Nie ma ekranu „GAME OVER”.
- Nowa kulka startuje z wyrzutni na parterze.

### Wspinanie i spadanie

- **[zmiana właściciela] Bez teleportu.** Piętra leżą fizycznie jedno nad
  drugim. Kulka wbita w Schody przejeżdża przez otwór w suficie do pasa wejścia
  piętra wyżej i wyjeżdża na stół u góry; kamera płynnie jedzie za nią.
  Spadająca kulka leci przez odpływ prosto we właz piętra niżej.
- **[zmiana] Przelot przez ukończone piętra.** Jeśli piętro docelowe jest
  ukończone (warunek schodów spełniony i zebrane wszystkie przedmioty, które tam
  leżą), „winda” w jego pasie wejścia pcha kulkę dalej w górę bez zatrzymania, a DMD pokazuje na chwilę nazwę
  mijanego piętra. Kulka zatrzymuje się na pierwszym piętrze, na którym coś zostało.
  Piętro z niepodniesionym przedmiotem „opcjonalnym na miejscu” zatrzymuje
  kulkę, więc gracz naturalnie po niego sięga.
- Spadnięcie zawsze przenosi kulkę o **jedno** piętro niżej, bez przelotu. Kulka
  wpada przez właz u góry piętra poniżej. Z parteru spada do piwnicy i przepada.
- Schody raz otwarte zostają otwarte.
- **[nowe] Strzałki do Schodów.** Na każdym piętrze przed wjazdem na Schody
  leżą 3 wkładki-strzałki (`chevron`) skierowane w wjazd. Gdy Schody są
  zamknięte, są zgaszone; gdy otwarte, światło biegnie po nich w stronę wjazdu
  (`ChaseLights`, ~0,8 s na cykl). Na parterze przy pierwszym otwarciu DMD
  dodatkowo mówi, że droga w górę stoi otworem.

### Ochrona kulki

- Czajnik (piętro 3) daje ochronę na następne wejście na wyższe piętro: przez
  10 s po przybyciu kulka spadająca między flipperami wraca na stół z dołu
  („Czajnik gwiżdże!”), zamiast spaść piętro niżej. Ładunek jest jeden; czajnik
  można odnowić ponownym trafieniem.
- **[zmiana właścicielki 2026-10-19] Ochrona musi być widoczna.** Kulka
  wyrzucana z dołu niewidzialną siłą wyglądała jak błąd. Ochrona to teraz
  bolec ratunkowy: podświetlony słupek wysuwa się między flipperami i fizycznie
  zamyka środkowy odpływ; 2 s przed końcem mruga. Wysuwa się na 10 s po
  pierwszym wystrzale kulki, po wejściu na piętro z ładunkiem czajnika i w
  multiballu. Kulka, która w tym czasie spadnie outlane'em na parterze, wraca
  do wyrzutni („Spokojnie, kulka wraca.”) i gracz wystrzeliwuje ją sam, już bez
  drugiej ochrony. W multiballu i epilogu kulka wraca z lampy, skąd wylatują
  dodatkowe kulki.

### Punkty

- **[zmiana]** Punkty zostają, ale są tłem: mały wynik na DMD, gdy nic nie jest
  opowiadane, rekord zapisany. Nie ma mnożników ani presji. Duże nagrody
  punktowe tylko w finale (jackpot statku).

### Podpowiedzi

- **Wkładki pod elementami mówią, co dalej**: miga = to jest następny krok,
  świeci stale = zrobione, ciemna = jeszcze niedostępne. Ten sam język na każdym
  piętrze.
- **[zmiana]** Jeśli przez 45 s na piętrze nie było postępu, DMD przypomina
  następny krok jednym zdaniem (tekst „hint” kroku z `floors.json`).
- Trafienie w zamknięty element (dziurka bez wymaganego przedmiotu) mówi, czego
  brakuje, np. „Zamknięte. Gdzieś musi być klucz…”. Ten sam tekst najwyżej raz
  na 20 s.
- Przy podniesieniu przedmiotu, który przyda się wysoko (lina, oliwiarka, klucz),
  DMD dodaje krótkie zdanie, że może się przydać.

## Opowieść na DMD

Wyświetlacz ma 128×32 punkty **[zmiana: było 96×16]**. Rodzaje wejść:

| Rodzaj | Kiedy | Czy zatrzymuje grę |
|---|---|---|
| **Wstęp piętra** | pierwsze wejście na piętro | nie: fizyka, łapki i wejście działają, tekst idzie równolegle w kolejce |
| **Scena w dziurce** | kluczowe zdarzenie w dziurce (kartka, radio, skrzynka) | nie: kulka wylatuje po czasie mechaniki, tekst czeka w kolejce za poprzednim |
| **Zdanie** | tabliczki, smaczki, podpowiedzi | nie, gra trwa |
| **Pasek** | drewno w piecu, ciężarki, strojenie radia | nie |
| **Przerywnik** | intro, zapłon, statek, świt | nie, animacja na całym panelu idzie równolegle z grą |

Zasady tekstu:

- Zdania po polsku, z polskimi znakami (fonty DMD dostaną ĄĆĘŁŃÓŚŹŻ).
- Jedna strona to dwie linie fontem 5×7. Dłuższy tekst dzieli się na strony
  automatycznie po słowach. Jedno zdarzenie ma najwyżej 3 strony.
- Ze zdaniem może iść obrazek 32×32 po lewej (kot, klucz, lampa, statek…).
  Tekst ma wtedy 96 kolumn.
- Scena w dziurce przy drugim i kolejnym razie pokazuje wersję krótką (pole
  `short`) albo tylko pierwszą stronę.
- Gdy nic nie jest opowiadane, tło DMD pokazuje nazwę piętra i mały wynik.

## Język wizualny stołu

Stół ma wyglądać jak drewniana podłoga latarni pomalowana jak blat automatu.
Bez bitmap, wszystko wektorowe.

1. **Podłoga piętra**: ciemny, ciepły ton, różny dla każdego piętra (deski,
   kamień, blacha), z winietą po rogach.
2. **Ciemność i światło**: dopóki piętro nie ma zapalonego światła, przykrywa je
   granatowy półmrok, a kulka niesie małą ciepłą poświatę jak latarka. Po
   zapaleniu półmrok w ciągu ~1,5 s ustępuje ciepłemu kręgowi światła wokół
   lampy. To najważniejsza nagroda wizualna każdego piętra.
3. **Symbole na podłodze**: każdy element ma pod sobą namalowany symbol (SVG,
   jednokolorowy rysunek kreską, kolor „farby”: kremowy lub ochra, lekko
   przezroczysty, obrócony o kilka stopni, żeby wyglądał na ręcznie malowany).
   Symbol jest 1,4–2× większy od elementu i wystaje spod niego. Litery
   N-A-F-T-A, B-E-C-Z-K-A i N-E-S-W też są malowane na podłodze w torach.
4. **Wkładki**: symbol pod elementem świeci, gdy element jest ważny (stany:
   ciemna / miga / świeci, jak w „Podpowiedziach”). Pod świecącym symbolem jest
   miękki krąg światła.
5. **Elementy fizyczne** malowane powściągliwie: mosiądz, żeliwo i drewno,
   półprzezroczyste nakładki bumperów, przez które widać symbol pod spodem.
6. **Efekty**: krótkie rozbłyski przy trafieniach, błyskawice na galerii, snop
   światła w finale.

Te same symbole SVG są ikonami przedmiotów w pasku stanu.

## Przedmioty

| Przedmiot | id | Skąd | Do czego | Na miejscu |
|---|---|---|---|---|
| Zapałki | `item.matches` | 1 Parter | światło każdego piętra, zapłon na 10 | wymagany |
| Klucz | `item.key` | 1 Parter | skrzynka z dziennikiem na 4 | opcjonalny |
| Nafta | `item.kerosene` | 2 Magazyn | zbiornik wielkiej lampy na 10 | wymagany |
| Lina | `item.rope` | 2 Magazyn | przypięcie się na galerii na 9 | opcjonalny |
| Dziennik | `item.logbook` | 4 Sypialnia | wyrwana ostatnia kartka na 7 | wymagany |
| Knot | `item.wick` | 6 Warsztat | uchwyt knota na 10 | wymagany |
| Oliwiarka | `item.oilcan` | 6 Warsztat | smarowanie mechanizmu na 8 | opcjonalny |

Stany w pasku: brak (pusty slot), posiadany (symbol świeci), użyty (symbol
przygaszony ze znaczkiem). Zapałki nie zużywają się.

## Kot

**[zmiana]** Kot starego latarnika pojawia się w kuchni (3). Od pogłaskania
(dziurka „kot”) siedzi na każdym wyższym piętrze jako mały namalowany symbol
przy lampie, a trafienie w niego daje mruczenie i haptykę. W epilogu zasypia
przy wielkiej lampie. Tak jest spełnione „towarzyszy przez całą noc”.

## Piętra

Typy elementów (słownik → komponent, szczegóły w architekturze):
tabliczka = `StandupTarget`, zbijane tabliczki = `TargetBank` z `DropTarget`,
dziurka = `KickoutHole`, spinner = `Spinner`, tor = `Rollover` w torze,
pętla = `LoopLane`, odbijacz = `Bumper` (miękki: mała sprężystość),
ruchomy cel = `Mover`, magnes = `Magnet`, uwięziona kulka = `CaptiveBall`,
mały flipper = `Flipper` z krótszym ramieniem, koło ratunkowe = `Kickback`.

**[nowe]** Koło ratunkowe: `Kickback` w lewym bocznym torze (outlane) na
każdym piętrze. Koło jest nagrodą, nie ładuje się samo: zapala je każdy
ukończony cel piętra (razem z jackpotem), na parterze trafienie migającego
toru iskier, a na piętrze 3 czajnik razem z ochroną kulki. Naładowane:
wkładka z kołem ratunkowym świeci. Kulka w torze zostaje
wystrzelona z powrotem w górę, dźwięk `rope_creak`, haptyka `hit`.

Każde piętro ma: flippery i procę na dole, właz u góry pośrodku (tędy wpada
kulka z góry), pas wejścia z boku (tędy przyjeżdża kulka z dołu) i Schody w
górnym rogu po przeciwnej stronie. **[zmiana]** Strony naprzemiennie: Schody
piętra N są po tej samej stronie co pas wejścia piętra N+1, więc wspinaczka
wygląda na ciągłą. Parter: wyrzutnia po prawej, Schody po lewej. Piętra
parzyste: wejście po lewej, Schody po prawej. Piętra nieparzyste (od 3):
wejście po prawej, Schody po lewej.

Kolumna „flagi” podaje identyfikatory dla `floors.json`. Warunek Schodów i
warunek ukończenia są zapisane przy każdym piętrze.

### 1. Parter

Wstęp: „Sztormowa noc. Drzwi latarni ustępują z jękiem. W środku ciemno i
zimno.”

| Element | Typ | Symbol na podłodze | Działanie | Flagi |
|---|---|---|---|---|
| Skrzynia | tabliczka, 3 trafienia, każde zapala kropkę | skrzynia | daje zapałki | `f1.crate` (licznik 0..3), `item.matches` |
| Lampa | dziurka | lampa naftowa | z zapałkami zapala światło piętra | `light.1` |
| Beczka | obiekt `TableProp`, 6 trafień, każde zapala literę B-E-C-Z-K-A, pęka po 3., rozpada się po 6. | litery wokół beczki | w szczątkach leży klucz | `f1.barrel` (licznik 0..6), `item.key` |
| Drzwi wejściowe | spinner | drzwi | klekoczą na wietrze, klimat | — |
| Wyrzutnia | `Plunger` | — | start kulki | — |

Schody: `light.1`. Ukończone: `light.1`, `item.key`.

### 2. Magazyn

Wstęp: „Skrzynie, liny i zapasy. Nafta stoi na dole, z dala od ognia.”

| Element | Typ | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Lampa na haku | tabliczka | lampa na haku | z zapałkami światło | `light.2` |
| Półki | 3 tory u góry; każdy przelot zapala następną literę N-A-F-T-A | półka; litery w torach | całe słowo daje naftę | `f2.kerosene` (licznik 0..5), `item.kerosene` |
| Liny | pętla, 3 przejazdy z rzędu (okno 6 s) | zwój liny | daje linę | `f2.ropes` (licznik), `item.rope` |
| Worki z mąką | 2 miękkie odbijacze, biały rozbłysk | worek | klimat | — |
| Mysz | ruchoma tabliczka na półce, „Pisk!” | mysia dziurka | smaczek | — |

Schody: `light.2`, `item.kerosene`. Ukończone: + `item.rope`.

### 3. Kuchnia

Wstęp: „Kuchnia. Piec wystygł, na stole stoi kubek.”

| Element | Typ | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Garnki | 3 odbijacze; każde odbicie dokłada drewna, pasek na DMD | garnek | pełny pasek przy 12 | `f3.firewood` (licznik 0..12) |
| Piec | dziurka aktywna przy pełnym pasku | piec | z zapałkami rozpala piec = światło | `light.3` |
| Kubek | tabliczka | kubek | „Herbata dawno wystygła. Ktoś wyszedł w pośpiechu.” | `f3.mug` |
| Czajnik | dziurka po rozpaleniu pieca | czajnik | gwiżdże, ładuje ochronę kulki | — (stan wachty) |
| Kot | dziurka po rozpaleniu pieca, mruczenie | kot | kot zostaje towarzyszem | `f3.cat` |

Schody: `light.3`, `f3.mug`. Ukończone: to samo.

### 4. Sypialnia

Wstęp: „Pokój starego latarnika. Łóżko zasłane, budzik tyka.”

| Element | Typ | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Lampka nocna | dziurka | lampka | z zapałkami światło | `light.4` |
| Skrzynka pod łóżkiem | dziurka, scena | skrzynka z kłódką | z kluczem daje dziennik; bez: „Zamknięte. Gdzieś musi być klucz…” | `item.logbook` (klucz → użyty) |
| Fotografie | 4 tabliczki-ramki, każda zdanie z życia latarnika | ramka | opcjonalne | `f4.photo1`…`f4.photo4` |
| Łóżko | 2 sprężyste odbijacze, skrzypienie | łóżko | klimat | — |
| Budzik | spinner, tyka i dzwoni | budzik | klimat | — |

Schody: `light.4`, `item.logbook`. Ukończone: to samo.

### 5. Pokój radiowy

Wstęp: „Radio szumi. Tylko odbiera — nadać nic się nie da.”

| Element | Typ | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Lampa biurkowa | tabliczka | lampa biurkowa | z zapałkami światło | `light.5` |
| Gałka strojenia | spinner; każdy obrót przesuwa wskazówkę na DMD, wskazówka powoli wraca | gałka ze skalą | wskazówka w zakresie statku = fala złapana na 20 s | stan chwilowy |
| Słuchawki | dziurka aktywna przy złapanej fali, scena | słuchawki | „…mgła… nie widzimy brzegu… szukamy światła…” | `f5.headphones` |
| Telegraf | 3 tabliczki mrugają jak Morse, trafienie w kolejności | klucz telegraficzny | wysyła „Słyszę was”, opcjonalne | `f5.telegraph` |
| Kable | odbijacze z iskrą | błyskawica-kabel | klimat | — |

Schody: `light.5`, `f5.headphones`. Ukończone: to samo.

### 6. Warsztat

Wstęp: „Warsztat. Pachnie olejem i żelazem.”

| Element | Typ | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Lampa warsztatowa | tabliczka | lampa | z zapałkami światło | `light.6` |
| Szpula knota | pętla, 3 przejazdy | szpula | rozwija knot | `f6.spool` |
| Nożyce | dziurka po szpuli | nożyce | odcina knot | `f6.shears` |
| Imadło | rząd 5 lampek z biegnącym światełkiem + tabliczka; trafienie przy środkowej | imadło | dopasowuje knot, daje knot | `item.wick` |
| Narzędzia na ścianie | zbijane tabliczki: młotek, obcęgi, śrubokręt | trzy narzędzia | dają oliwiarkę | `f6.hammer`, `f6.pliers`, `f6.screwdriver`, `item.oilcan` |
| Kowadło | metaliczny odbijacz, „dzyń” | kowadło | klimat | — |

Schody: `light.6`, `item.wick`. Ukończone: + `item.oilcan`.

### 7. Pokój map

Wstęp: „Mapy wybrzeża przypięte do ścian. Na stole kompas.”

| Element | Typ | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Lampa nad stołem | tabliczka | lampa wisząca | z zapałkami światło | `light.7` |
| Kompas | 4 tory N, E, S, W; strzałka podświetla następny | róża wiatrów, litery w torach | 4 trafienia zaznaczają skały | `f7.compass` (licznik 0..4) |
| Wyrwana kartka | dziurka aktywna z dziennikiem, scena | kartka | „Zachorowałem. Schodzę do wioski po pomoc. Kto to czyta — zapal światło za mnie.” | `f7.page` (dziennik → użyty) |
| Igła kompasu **[nowe]** | magnes pod różą wiatrów; łapie kulkę na 1 s i wypuszcza w stronę toru wskazanego strzałką | igła kompasu | pomaga celować w tory | — |
| Globus | spinner z szelestem | globus | klimat | — |
| Zwinięte mapy | miękkie odbijacze | zwój mapy | klimat | — |
| Luneta | wąska dziurka | luneta | „W oddali… słabe światła statku.” | — |

Schody: `light.7`, `f7.compass` = 4, `f7.page`. Ukończone: to samo.

### 8. Pokój zegarowy

Wstęp: „Mechanizm obrotu stoi. Nikt go nie nakręcał.”

| Element | Typ | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Lampa przy mechanizmie | tabliczka | lampa | z zapałkami światło | `light.8` |
| Smarowanie | dziurka aktywna z oliwiarką; bez: „Mechanizm zgrzyta. Trzeba go naoliwić…” | kropla oleju | naoliwia | `f8.oiled` (oliwiarka → użyta) |
| Korba | spinner po naoliwieniu; obroty napełniają pasek ciężarków | korba | pełny przy 10 | `f8.weights` (licznik 0..10) |
| Wskazówki | 3 płytki na lewej krawędzi tarczy (9, 10, 11), zgodnie z ruchem wskazówek, aktywne przy pełnym pasku; zła kolejność cofa | SequenceTargets | nastawia zegar, rusza mechanizm | `f8.mechanism` |
| Zębatki | 2–3 kinematyczne koła zębate kręcące się po uruchomieniu; wejście na Schody jest między nimi | koło zębate | jedyne piętro, które zmienia układ | — |
| Wahadło i dzwon **[nowe]** | uwięziona kulka w krótkim kanale; mocne trafienie wybija ją w dzwon, „bong” | wahadło | smaczek; każdy „bong” dokłada 1 do paska ciężarków | — |

Schody: `light.8`, `f8.mechanism`. Ukończone: to samo.

### 9. Galeria

Wstęp: „Na zewnątrz. Wiatr wyje, deszcz bije o żelazo.”

| Element | Typ | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Przypięcie liną | dziurka aktywna z liną; bez: „Wiatr jest za silny. Bez liny ani kroku…” | karabińczyk z liną | do przypięcia reszta piętra jest ciemna, a podmuchy silniejsze | `f9.rope` (lina → użyta) |
| Latarnia sztormowa | tabliczka, aktywna po przypięciu | latarnia sztormowa | z zapałkami światło | `light.9` |
| Podmuchy | co 8–14 s wiatr spycha kulkę w bok; DMD 1,5 s wcześniej: „Nadchodzi podmuch…” | strzałki wiatru | — | — |
| Szyby laterny | 6 zbijanych tabliczek, każda przeciera szybę z soli | szyba | — | `f9.pane1`…`f9.pane6` |
| Balustrada | metalowe odbijacze, deszcz o żelazo | — | klimat | — |
| Błyskawice | stół na moment się rozjaśnia, potem grzmot | — | klimat | — |
| Mały flipper **[nowe]** | krótki flipper w połowie wysokości po stronie Schodów, ruszany tym samym wejściem co flipper po tej stronie | — | sięga górnych szyb | — |

Schody (do laterny): `f9.rope`, `light.9`, 6 szyb. Ukończone: to samo.

### 10. Laterna (finał)

Wstęp: „Laterna. Wielka lampa czeka, zimna i ciemna.”

| Element | Typ | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Zbiornik lampy | dziurka z naftą | kanister | wlewa naftę | `f10.kerosene` |
| Uchwyt knota | dziurka z knotem | knot | zakłada knot | `f10.wick` |
| Wielka lampa | środkowa dziurka, aktywna po nafcie i knocie | wielka lampa | z zapałkami zapala latarnię → finał | `light.10` |
| Soczewka | po zapłonie snop światła obraca się po stole | soczewka Fresnela | trafienie w oświetlony element = bonus | — |
| Mały flipper **[nowe]** | jak na galerii, po lewej w połowie wysokości | — | celowanie w statek | — |
| Statek | ruchomy cel przy górnej krawędzi, płynie między 4 skałami z piętra 7 | statek | trafienia w oświetlony snopem statek prowadzą go na bezpieczną wodę | `f10.ship` (licznik 0..6) |

Na laternie nie ma Schodów. Spadnięcie: w multiballu dodatkowe kulki znikają,
ostatnia spada na galerię.

Finał:

1. **Zapłon**: stół gaśnie na sekundę i rozbłyska. Narasta dźwięk i haptyka, na
   pasku stanu zapalają się po kolei lampki 9 niższych pięter.
2. **Multiball**: pierwszy raz w grze trzy kulki naraz, 20 s ochrony kulek.
   Każde trafienie w oświetlony statek podnosi jackpot.
3. **Ocalenie**: po 6 trafieniach statek mija skały, syrena, radio: „Widzimy
   światło! Dziękujemy!”. Pełna feeria świateł, dźwięków i wibracji.
4. **Epilog** (przerywnik na DMD): cisza, świt. Wiadomość z wioski: stary
   latarnik zdrowieje i dziękuje następcy. Kot zasypia przy wielkiej lampie.
   Na końcu krótkie napisy (przewijany tekst na DMD).

Po epilogu gra zostaje na stole w trybie „spokojna noc”: wszystko świeci,
można grać dalej do końca wachty. Następna wachta zaczyna noc od nowa.

Nagrody za smaczki:

- **Telegraf (5)**: w finale statek odpowiada światłem, a ochrona kulek w
  multiballu trwa 40 s zamiast 20. Dodatkowe zdanie w epilogu.
- **Wszystkie fotografie (4)**: dodatkowe zdanie od starego latarnika w epilogu.

## Potrząśnięcie stołem [nowe]

Gdy kulka utknie albo leci w złą stronę, gracz potrząsa telefonem: kulki na
piętrze dostają lekki pchnięcie w kierunku ruchu telefonu (pozioma składowa,
przeliczona na oś stołu), dźwięk `wood_creak`, krótka haptyka. Najwyżej raz na
0,8 s. Bez kary za przechylenie (nie ma TILT), to przytulna gra. Na desktopie
klawisz `N` pcha kulkę w górę. Dodatkowo kulka, która stoi w miejscu dłużej niż
5 s poza dziurką, wyrzutnią i sceną, sama dostaje delikatny podskok.

## Nagrody po drodze [nowe]

Drobne nagrody między krokami fabuły. Nic nie odlicza czasu i nic nie karze;
wszystko działa na każdym piętrze, poza opisanymi wyjątkami.

1. **Rosnące dzwoneczki.** Każde trafienie elementu (odbijacz, tabliczka,
   spinner, tor, dziurka) w ciągu 2,5 s od poprzedniego gra następną nutę gamy
   C-dur (8 stopni, `chime_1`…`chime_8`). Przerwa dłuższa niż 2,5 s zaczyna od
   pierwszej nuty. Ósma nuta: akord `chime_chord`, krótki rozbłysk wszystkich
   wkładek piętra, haptyka `hit`, punkty ×10, gama zaczyna się od nowa.
   Dźwięk dzwoneczka zastępuje wtedy dźwięk elementu tylko przy odbijaczach;
   reszta gra oba.
2. **Celny wyrzut** (parter). U góry parteru 3 tory „iskry”. Przy każdym
   wyrzucie z wyrzutni jeden z nich mruga (losowo), aż kulka wpadnie w któryś
   tor albo minie 4 s. Trafienie w mrugający tor: DMD „Celny strzał!”,
   dźwięk `chime_chord`, haptyka `item_get`, naładowanie koła ratunkowego
   piętra (także przed czajnikiem) i punkty. Pudło nic nie odbiera.
3. **Kłębek wełny** (od pogłaskania kota). Trafienie namalowanego kota na
   piętrze 3–9 (najwyżej raz na 2 minuty) wyrzuca z miejsca kota drugą kulkę:
   kłębek wełny (inny wygląd, ten sam ciężar). Przez 30 s obie kulki są
   chronione (spadnięta wraca). Potem kłębek gra dalej aż do utraty, a jego
   utrata nic nie kosztuje. Kłębek znika (DMD „Kłębek się odtoczył.”), gdy
   opuści piętro albo gdy główna kulka zmieni piętro. Mruczenie przy wyrzucie.
   Na laternie (10) kłębka nie ma, finałowy multiball zostaje największy.
4. **Zapalenie światła jako wielka chwila.** Czas zwalnia do 30% na 0,3 s,
   od lampy rozchodzi się fala światła: wkładki rozbłyskują po kolei według
   odległości od lampy (≈ 600 ms na całe piętro), stół drga raz (4 px,
   200 ms), haptyka `light_on`, potem zwykłe rozjaśnienie mroku.

## Zmiany względem oryginału

| Zmiana | Dlaczego |
|---|---|
| Cozy zapis i brak game over | Rozstrzyga otwartą kwestię zgodnie z nastrojem gry. Kulki nadal dają rytm i stawkę na jedno posiedzenie. |
| Przelot przez ukończone piętra | Bez niego każda kulka po stracie wspina się od parteru przez 8 skończonych pięter. Przelot zachowuje powroty po przedmioty, bo piętro z niepodniesionym przedmiotem zatrzymuje kulkę. |
| Spadek bez przelotu | Spadek ma kosztować; jedno piętro to łagodna, ale odczuwalna kara. |
| Sceny w dziurkach trzymają kulkę | Na prawdziwym stole też tak jest: kulka czeka w dziurce, a wyświetlacz opowiada. Bez tego dłuższego zdania nie da się przeczytać w trakcie gry. |
| Wstęp piętra nie zatrzymuje fizyki | Decyzja właściciela: nic na DMD nie pauzuje gry; teksty idą w kolejce równolegle. |
| DMD 128×32 + pasek stanu w QML | 96×16 mieści ~10 znaków. 128×32 mieści dwie linie 5×7 i obrazek 32×32. Ikony przedmiotów w DMD walczyłyby z tekstem, więc idą do osobnego paska. |
| Symbole malowane pod elementami | Prośba właściciela gry. Daje czytelność bez grafiki rastrowej. |
| Ochrona kulki na starcie wyrzutni | Kulka z wyrzutni nie przepada od razu w piwnicy. |
| Podpowiedź po 45 s | Cozy: gracz nie utknie. |
| Strony Schodów naprzemiennie i ciągle | Wspinaczka wygląda jak jedna klatka schodowa. |
| Kot na kolejnych piętrach | Spełnia zdanie fabuły „towarzyszy przez całą noc”. |
| Telegraf wydłuża ochronę w multiballu | Nagroda, którą czuć w grze, nie tylko w epilogu. |

## Otwarte kwestie — rozstrzygnięcia

- Zasady kulek: cozy zapis, bez game over (wyżej).
- Freemium: **później**. Propozycja: piętra 1–4 za darmo, płatne od pokoju
  radiowego (5), bo to punkt zwrotny fabuły i dobry cliffhanger („z góry słychać
  trzaski radia…”). Nie wchodzi w zakres obecnych zadań.
- Fotografie i telegraf: nagrody opisane wyżej.

## Później (poza obecnym zakresem)

Menu, ustawienia (czułość stukania, dźwięk, haptyka), album zdań i fotografii,
ekran napisów, „Nowa noc”, płatności, zapętlone dźwięki tła (wiatr, deszcz),
lepsze nagrania dźwięków, ikona, splash, nazwa pakietu, wersja angielska.
