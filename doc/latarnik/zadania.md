# Latarnik — zadania i agenci

Plan wykonania [gra.md](gra.md) według [architektura.md](architektura.md).
Zakres: **rozgrywka**. Menu, ustawienia, płatności, szlif APK i cała otoczka
gry są w sekcji „Później” i nie wchodzą w te zadania.

Trzech agentów uruchamianych po kolei przez właściciela gry. Każdy zaczyna od
przeczytania tego pliku i architektury, robi swoje zadania po kolei, po każdym
commituje i odhacza je w sekcji „Stan” na końcu tego pliku.

| Agent | Model | Rola | Zadania |
|---|---|---|---|
| 1 | **Haiku 5.5** | mechaniczne fundamenty, które da się sprawdzić narzędziem | T01–T05 |
| 2 | **Sonnet 5.5** | większość implementacji według kontraktów z architektury | T10–T21 |
| — | właściciel | test na telefonie, nagrania stukania, uwagi | U1 |
| 3 | **Opus 5.5** | najważniejsze rzeczy, strojenie, przegląd i weryfikacja całości | T30–T36 |

Dlaczego taki podział: najdroższe tokeny idą tam, gdzie liczy się osąd
(finał, teksty, strojenie stukania, balans, przegląd), a nie w przepisywanie
danych i rutynowy QML. Kontrakty w architekturze są na tyle dokładne, że
Sonnet nie musi projektować. Haiku dostaje tylko zadania, które ma czym
sprawdzić (arkusz glifów, parser JSON, lista plików).

## Twarde zasady (wszyscy agenci)

- **Kod tylko po angielsku**: każda nazwa, id, flaga, klucz i nazwa pliku.
  Polski tylko w tekstach dla gracza (`texts_pl.json`, `name` piętra) i w `doc/`.
- **Zero komentarzy w kodzie**, w żadnym języku ani typie pliku.
- Szczegóły: „Zasady dla implementujących” w architekturze. Agent 3 w T36
  sprawdza obie zasady na całym diffie.

## Zasady oszczędzania tokenów (wszyscy agenci)

- Czytaj tylko pliki wymienione w zadaniu i te, które edytujesz. Do szukania
  używaj `grep`, nie czytaj całych katalogów. Nie czytaj `third_party/`,
  `libs/` (poza wskazanymi plikami) ani logów w całości: wyszukuj w nich
  `error`/`warning`.
- Z [gra.md](gra.md) czytaj tylko sekcje pięter, nad którymi pracujesz.
- Zrzuty ekranu oglądaj tylko w punktach weryfikacji wskazanych w zadaniu, jeden
  na stan, w skali 0,5.
- Nie uruchamiaj subagentów.
- Build: `cmake --build build-desktop --parallel`; testy: `ctest --test-dir
  build-desktop --output-on-failure`. Build Androida: tak jak przy DMD
  (`build-android`, Qt 6.10.3, Docker z `libs/docker`); sprawdź polecenie w
  `libs/README.md` albo `libs/scripts/`, zanim zgadniesz.
- Commit po każdym zadaniu (zasady commitów w architekturze). Bez `git push`.
- Gdy kontrakt z architektury okaże się niewykonalny, wybierz najprostsze
  rozwiązanie zgodne z jego intencją i zapisz odstępstwo jednym zdaniem w
  „Stanie”.

## Agent 1 — Haiku 5.5

### T01 Polskie znaki w fontach DMD

Pliki: `dmd/fonts/3x5.dmd`, `5x7.dmd`, `8x8.dmd`, `dmd/src/dmdfont.cpp`,
`dmd/tests/tst_dmdfont.cpp`.

- Dodać glify `Ą Ć Ę Ł Ń Ó Ś Ź Ż` do każdego fontu (w formacie `glyph Ą` albo
  `glyph 0x104`). Akcenty mieszczą się w komórce fontu: litera bazowa może
  stracić jeden wiersz wysokości. W `8x8` (pogrubiony, rozciągnięty `5x7`) tak
  samo jak pozostałe glify.
- Małe `ą ć ę ł ń ó ś ź ż` mają rysować się jak wielkie, tak jak małe litery
  ASCII. Jeśli mapowanie małych na wielkie działa tylko dla ASCII, poprawić je
  w `DmdFont` (`QChar::toUpper`).
- Test: napis „Zażółć gęślą jaźń ŻÓŁW” nie trafia na glif zastępczy `?` w
  żadnym foncie.

Weryfikacja: testy DMD przechodzą; `dmdcheck --sheet` dla trzech fontów do
`tmp/`, obejrzeć arkusze (3 obrazki).

### T02 Harness zrzutów

Plik: `src/src/main.cpp`. Zmienne `LIGHTHOUSE_ROOT`, `LIGHTHOUSE_GRAB`,
`LIGHTHOUSE_GRAB_MS`, `LIGHTHOUSE_ARGS` według architektury, tylko w buildach
Debug na desktopie. Zrzut okna (`QQuickWindow::grabWindow`) do PNG, potem
wyjście z kodem 0.

Weryfikacja: `env QT_QPA_PLATFORM=offscreen LIGHTHOUSE_GRAB=tmp/grab.png
build-desktop/src/box2d_app` tworzy PNG z obecną grą; obejrzeć raz.

### T03 Dane fabuły

Nowe pliki: `src/story/floors.json`, `src/story/texts_pl.json`; rejestracja
w `src/CMakeLists.txt` jako zasoby `qrc:/story/`.

- Przepisać z [gra.md](gra.md) wszystkie 10 pięter według schematu z
  architektury: `index`, `id`, `name`, `intro`, `entrySide`, `stairsSide`,
  `steps` (z `produces`, `requires`, `hint`, `element`), `stairs`, `done`,
  `theme`. Wszystkie id, flagi i klucze po angielsku, dokładnie te z gra.md
  (np. `item.matches`, `f3.mug`); po polsku tylko `name` piętra.
- Każde zdanie z gra.md trafia do `texts_pl.json` dokładnie w tym brzmieniu.
  Brakujące teksty (podpowiedzi, teksty zamkniętych elementów, przelot,
  ochrona kulki, koniec wachty, finał, epilog, zdania fotografii) dopisać
  krótko i oznaczyć polem `"draft": true`. Agent 3 je dopracuje.
- Skrypt `tmp/check_story.py`: oba pliki się parsują, każdy `textId` istnieje,
  każda flaga z `stairs`/`done`/`requires` jest w czyimś `produces`.

Weryfikacja: skrypt kończy się bez błędów.

### T04 Dźwięki proceduralne

Plik: `src/sounds/generate.py` (rozszerzyć). Wygenerować wszystkie nazwy z
listy w architekturze (sekcja „Dźwięk i haptyka”) jako WAV 44,1 kHz mono w
`src/sounds/`, dopisać je do zasobów w `src/CMakeLists.txt`. Ciepłe barwy:
drewno = krótki szum filtrowany + niski ton, dzwonki = kilka harmonicznych z
wykładniczym wybrzmieniem, wiatr = filtrowany szum z obwiednią. Bez trzasków
na początku i końcu (fade 5 ms).

Weryfikacja: skrypt w `tmp/` wypisuje długość i szczyt każdego pliku; długości
w limitach, szczyt około -3 dBFS.

### T05 Tożsamość aplikacji i porządek w dokumentach

- `app.env`: `APP_NAME=Latarnik`, `APPIMAGE_COMMENT`; tytuł okna w `main.qml`.
  Nazwy pakietu Androida **nie zmieniać** (decyzja właściciela).
- `doc/game-design.md`: na górze jedno zdanie, że dokument jest
  nieaktualny i zastępuje go `doc/latarnik/gra.md`.

Weryfikacja: build desktop przechodzi.

## Agent 2 — Sonnet 5.5

Kolejność ma znaczenie: rdzeń (T10–T15) przed elementami (T16), narzędzia
testowe (T17) przed piętrami (T18–T20).

### T10 Symbole SVG: klasa i komponenty

`Decal.qml` (renderowanie jak w `libs`: `ColoredSvgProvider` + `Image`),
`Insert.qml`, `LightPool.qml`, `tst_symbols`, `tools/SymbolSheet.qml`,
linkowanie `Qt6::Svg`. Kontrakt i zasady w architekturze („Decal.qml”,
„Wygląd stołu”). Na start 3 symbole testowe (lampa, kot,
garnek).

Weryfikacja: test; zrzut `SymbolSheet` (krawędzie gładkie, kolory, pulsowanie
widoczne w dwóch zrzutach w różnym czasie).

### T11 Zestaw symboli

Wszystkie symbole z kolumny „Symbol” w gra.md (10 pięter) + 7 przedmiotów +
litery `letter_*.svg` + `stairs`, `hatch`, `cat_sit`. Zasady rysowania z
architektury. Spójny styl to warunek: najpierw 5 symboli, zrzut arkusza,
poprawka stylu, dopiero potem reszta.

Weryfikacja: `tst_symbols` (wszystkie pliki renderują się), zrzut
pełnego arkusza.

### T12 QuestState

`queststate.*` jako singleton `Quest`, zapis w QSettings, `tst_queststate`,
`tst_storydata` (z symulacją przejścia gry). Kontrakt w architekturze.

Weryfikacja: oba testy; błędy w danych z T03 poprawić w JSON-ach.

### T13 DMD jako narrator

- Biblioteka DMD: `DmdFont` łamanie tekstu po słowach i
  `DotMatrixDisplay.paginate(...)` + test w `dmd/tests`.
- `Narrator.qml` według architektury; panel 128×32 w `LighthouseGame`;
  `src/dmd/story/status.dmd`; ikony 32×32 w `src/dmd/story/icons/` dla
  przedmiotów, kota, lampy, statku, radia (styl DMD: kilka odcieni bursztynu).
- Przerywniki pełnego panelu na razie jako proste sceny: `intro` (sztorm,
  drzwi), `light_on` (rozbłysk lampy). Resztę zrobi agent 3.

Weryfikacja: `dmdcheck --strict` na wszystkich nowych plikach; zrzuty panelu
z dwulinijkowym zdaniem z polskimi znakami i z ikoną.

### T14 Rdzeń gry

`LighthouseGame.qml`, `GameFlow.qml`, `FloorStage.qml` (teleport ze zrzutem i
przesunięciem), `BallManager.qml`, `FloorFrame.qml` (z `TableFrame`: wejście,
wyrzutnia, Schody z zasuwą, właz, odpływ), `Floor.qml`, `Darkness.qml`,
`BallGlow.qml`, `StatusStrip.qml`, `Theme.qml`, `DevPanel.qml`. `main.qml`
ładuje `LighthouseGame.qml`. Na tym etapie piętra 1–3 to puste `Floor` z ramą
(do sprawdzenia przejść). Po działającym przejściu usunąć `PinballGame.qml`,
`PinballDemo.qml`, `Section*.qml`, `TableFrame.qml` i stare metody
`GameSound`/`GameHaptics`, które przestaną być używane.

Weryfikacja: w `DevPanel` przejście w górę i w dół, przelot przez ukończone
piętro (ustawionym przez `devGrant`), utrata kulki na parterze, koniec wachty;
zrzuty: start, ciemne piętro, zapalone piętro.

### T15 Sterowanie

`FlipperInput.qml`, `TapFilter` + `tst_tapfilter` (syntetyczne przebiegi),
`TapSensor` z mostem Java/JNI i zapisem CSV, wyciszenie przy haptyce. Na
desktopie tylko klawisze i dotyk.

Weryfikacja: test; build Androida się kompiluje (most Java w paczce).

Podział: `TapSensor` z mostem Java/JNI robi agent 1 (Haiku), `FlipperInput`
i podpięcie agent 2.

### T16 Elementy stołu, dźwięk, haptyka

Typy z tabeli „Elementy stołu (kit)” + rozszerzenia `KickoutHole`, `Bumper`,
`Spinner`; `GameSound.play`, `GameHaptics.play`/`pattern`.

Weryfikacja: `tools/` mała scena z każdym elementem (zrzut), build.

Podział: nowe typy w `kit/` i scenę robi agent 3 (Kestrel), rozszerzenia
`Bumper`/`Spinner`/`KickoutHole` i `GameSound`/`GameHaptics` agent 2.
Przerywniki DMD z T32 też agent 3, od razu.

### T17 Narzędzia weryfikacji pięter

`FloorShot.qml`, `QuestWalk.qml`, `ShotTest.qml` według architektury.

Weryfikacja: działają na pustym piętrze testowym z jedną tabliczką i jedną
dziurką.

Podział: T17 i T32 robi agent 3 (Kestrel), żeby agent 2 szedł od T16 prosto do
T18.

### T18 Piętra 1–4

`Floor01GroundFloor.qml` … `Floor04Bedroom.qml` według gra.md: układ elementów,
symbole pod elementami, wkładki ze stanami, teksty, dźwięki, haptyka, stan
odtwarzany z `Quest`. Przed układaniem elementów przeczytać tylko sekcje
tych pięter.

Weryfikacja na każdym piętrze: `QuestWalk` przechodzi; `ShotTest` spełnia
kryteria (raport w `tmp/`); `FloorShot` w stanach `dark` i `lit` (2 zrzuty na
piętro).

### T19 Piętra 5–7

Jak T18. Strojenie radia: wskazówka na DMD przez `Narrator.meter`.

### T20 Piętra 8–9

Jak T18, z `Gear` (wejście na Schody między zębatkami), `WindGust`,
`LightningFlash`, `Mover`. `ShotTest` dla piętra 8 przy kręcących się
zębatkach (kilka faz startowych).

### T21 Paczka do testu

Build Androida (APK debug z `DevPanel` dostępnym gestem: przytrzymanie
lewego górnego rogu 2 s). W „Stanie” krótka instrukcja dla właściciela:
co sprawdzić, jak nagrać stukanie i jak pobrać CSV z telefonu (`adb`).

## U1 — właściciel gry (telefon)

Decyzja właściciela: test na telefonie dopiero na samym końcu, po T36. Agent 3
robi T31 na danych syntetycznych (domyślna czułość, testy z wygenerowanymi
przebiegami), a T34 na podstawie `ShotTest` i `QuestWalk`, bez uwag testera.
Strojenie na nagraniach i uwagi testera to osobna runda po U1.

1. Zainstalować APK, zagrać piętra 1–9 (skoki przez `DevPanel`).
2. Nagrać stukanie: włączyć zapis (`T`), po 20 stuknięć w lewy i prawy bok,
   20 dotknięć ekranu, 30 s chodzenia z telefonem; pobrać CSV do
   `src/tests/data/tap/` (nazwy: `left.csv`, `right.csv`, `touch.csv`,
   `walk.csv`).
3. Spisać uwagi w `doc/latarnik/uwagi-testera.md`: co za trudne, co nieczytelne,
   co klatkuje, jak działa stukanie, które teksty za szybkie.

## Agent 3 — Opus 5.5

### T30 Przegląd rdzenia

Przegląd `QuestState`, `GameFlow`, `FloorStage`, `BallManager`, `Narrator`,
`FloorFrame` względem architektury: błędy w przejściach (kulka w trakcie
animacji, odpływ w trakcie sceny, dwie kulki naraz w czujniku), zapis przy
zamknięciu, wycieki obiektów przy podmianie piętra. Poprawić znalezione
błędy, dopisać brakujące przypadki w testach.

### T31 Strojenie stukania

Na nagraniach z U1: znak osi, próg, okna, odrzucanie dotyku i chodzenia.
Nagrania jako dane `tst_tapfilter`; cel: ≥ 95% stuknięć poprawnie, 0
fałszywych na `touch.csv` i `walk.csv`. Domyślna czułość ustawiona.

### T32 Laterna i finał

`Floor10Lantern.qml`, `Beam`, statek (`Mover` między skałami z piętra 7),
sekwencja finału (zapłon, multiball 3 kulek, ochrona 20/40 s, jackpot,
ocalenie), epilog i napisy na DMD, tryb „spokojna noc”. Przerywniki DMD:
zapłon, statek mija skały, świt, kot śpiący przy lampie. Haptyka narastająca
przez `GameHaptics.pattern`.

Weryfikacja: `QuestWalk` przechodzi przez finał; `ShotTest` piętra 10;
zrzuty zapłonu i epilogu.

### T33 Teksty i przerywniki

Przepisać wszystkie teksty `draft` i przejrzeć resztę: jeden głos narratora
(spokojny, ciepły, krótki), spójne nazwy, lata 20., limity stron. Przerywniki
DMD kluczowych scen: intro, kartka, radio. `tst_storydata` i `dmdcheck
--strict` przechodzą.

### T34 Balans i uwagi testera

`ShotTest` dla wszystkich pięter, poprawki układów, które nie spełniają
kryteriów; wszystkie punkty z `uwagi-testera.md` (każdy: poprawione albo
uzasadnione w „Stanie”). Czasy: trzymanie w dziurkach, długość stron,
podpowiedź 45 s, siła podmuchów.

### T35 Przegląd wizualny

Zrzuty `FloorShot` 10 pięter (`dark` i `lit`) + `SymbolSheet`: spójność
stylu, czytelność symboli pod elementami, kontrast wkładek, kolory tylko z
`Theme`. Poprawki symboli i palety.

### T36 Weryfikacja końcowa

Wszystkie testy, `QuestWalk` dla całej gry, `dmdcheck --strict` na
`src/dmd/`, build desktop i Android, przegląd całego diffu od początku pracy
agenta 1 (`git diff` od commita sprzed T01): martwy kod, komentarze w kodzie,
kolory spoza `Theme`, teksty w QML zamiast katalogu, nowe moduły Qt. Aktualizacja
`architektura.md` o odstępstwa. APK dla właściciela do ostatniego testu.

### T37 Tłumaczenia (przed T36)

Infrastruktura języków bez nowego tekstu: właściwość `language` (domyślnie
z ustawień systemu, rezerwa `pl`), `QuestState.loadData` bierze
`texts_<lang>.json`, przełączenie języka w trakcie przeładowuje teksty i
`QTranslator`. `qt_add_translations` z `.ts` dla `pl` (sprawdź `lupdate` i
`lrelease` na desktopie i w obrazie Dockera; bez nich ładowanie `.qm` ręcznie).
Audyt: każdy napis w QML przez `qsTr()`, żadnych polskich zdań w kodzie.
Rzeczy zależne od języka w rozgrywce (słowa z liter na celach, np. BECZKA)
przenieść do danych języka. Test przełączenia `pl` na atrapę języka. Menu
wyboru języka powstaje razem z menu gry, poza zakresem.

## Modele przy zadaniach

| Zadanie | Model | Uzasadnienie |
|---|---|---|
| T01 glify | Haiku | małe przeróbki istniejących glifów, sprawdzane arkuszem |
| T02 harness | Haiku | kilkanaście linii C++ według opisu |
| T03 dane | Haiku | przepisanie tabel z gra.md, sprawdzane skryptem |
| T04 dźwięki | Haiku | rozszerzenie istniejącego generatora, sprawdzane skryptem |
| T05 nazwy | Haiku | trywialne |
| T10–T17 rdzeń i kit | Sonnet | dużo kodu według kontraktów |
| T18–T20 piętra 1–9 | Sonnet | powtarzalny wzór, kryteria z `ShotTest`/`QuestWalk` |
| T21 paczka | Sonnet | build i instrukcja |
| T30 przegląd rdzenia | Opus | wyszukiwanie błędów stanu i przejść |
| T31 stukanie | Opus | analiza sygnału na prawdziwych danych |
| T32 finał | Opus | najważniejsza scena gry, multiball i synchronizacja |
| T33 teksty | Opus | jakość polskiej prozy i spójność głosu |
| T34 balans | Opus | osąd rozgrywki |
| T35 wygląd | Opus | osąd wizualny |
| T36 weryfikacja | Opus | przegląd całości |

Jeśli arkusz glifów z T01 albo dźwięki z T04 wyjdą słabo, właściciel może
powtórzyć te zadania Sonnetem; reszta planu się nie zmienia.

## Prompty do uruchomienia

Agent 1 (model Haiku 5.5):

> Jesteś agentem 1 projektu Latarnik. Przeczytaj `doc/latarnik/zadania.md` i
> `doc/latarnik/architektura.md`. Wykonaj po kolei zadania T01–T05 z sekcji
> „Agent 1”, przestrzegając „Zasad oszczędzania tokenów” i „Zasad dla
> implementujących”. Po każdym zadaniu: weryfikacja z opisu, commit, odhaczenie w
> „Stanie”. Nie rób zadań innych agentów. Na końcu dopisz w „Stanie” odstępstwa
> i znane problemy (najwyżej 5 linii).

Agent 2 (model Sonnet 5.5):

> Jesteś agentem 2 projektu Latarnik. Przeczytaj `doc/latarnik/zadania.md` i
> `doc/latarnik/architektura.md`; z `doc/latarnik/gra.md` czytaj sekcje, których
> wymaga bieżące zadanie. Sprawdź w „Stanie”, co jest zrobione, i kontynuuj od
> pierwszego nieodhaczonego zadania z T10–T21. Przestrzegaj kontraktów z
> architektury, „Zasad oszczędzania tokenów” i „Zasad dla implementujących”.
> Po każdym zadaniu: weryfikacja z opisu, commit, odhaczenie w „Stanie” z
> jednym zdaniem o odstępstwach. Na końcu instrukcja dla właściciela z T21.

Agent 3 (model Opus 5.5):

> Jesteś agentem 3 projektu Latarnik: robisz najważniejsze części, stroisz,
> sprawdzasz i przeglądasz całość. Przeczytaj `doc/latarnik/zadania.md`,
> `doc/latarnik/architektura.md`, `doc/latarnik/gra.md` i
> `doc/latarnik/uwagi-testera.md`. Kontynuuj od pierwszego nieodhaczonego
> zadania z T30–T36. Nie ufaj odhaczeniom poprzednich agentów bez sprawdzenia:
> każdą weryfikację, na której opierasz pracę, uruchom ponownie. Po każdym
> zadaniu: commit i odhaczenie w „Stanie”. Na końcu raport dla właściciela:
> co działa, co nie, co zostało na „Później”.

Prompty dają się wznowić: jeśli sesja agenta się skończy, ten sam prompt
zaczyna od pierwszego nieodhaczonego zadania.

## Później (poza zakresem)

Menu, ekran startowy, ustawienia (czułość stukania, dźwięk, haptyka), album
zdań i fotografii, ekran napisów, „Nowa noc”, płatności (propozycja w gra.md),
zapętlone dźwięki tła (wymaga pętli w `SoundPool` z `libs`), nagrania
dźwięków zamiast proceduralnych, ikona, splash, nazwa pakietu, wersja
angielska, szlif APK do sklepu.

## Stan

- [x] T01 Polskie znaki w fontach DMD
- [x] T02 Harness zrzutów
- [x] T03 Dane fabuły
- [x] T04 Dźwięki proceduralne
- [x] T05 Tożsamość aplikacji i porządek w dokumentach
- [x] T10 Symbole SVG: klasa i komponenty
- [x] T11 Zestaw symboli
- [x] T12 QuestState
- [x] T13 DMD jako narrator
- [x] T14 Rdzeń gry
- [x] T15 Sterowanie
- [x] T16 Elementy stołu, dźwięk, haptyka
- [ ] T17 Narzędzia weryfikacji pięter
- [ ] T18 Piętra 1–4
- [ ] T19 Piętra 5–7
- [ ] T20 Piętra 8–9
- [ ] T21 Paczka do testu
- [ ] U1 Test na telefonie i nagrania
- [ ] T30 Przegląd rdzenia
- [ ] T31 Strojenie stukania
- [ ] T32 Laterna i finał
- [ ] T33 Teksty i przerywniki
- [ ] T34 Balans i uwagi testera
- [ ] T35 Przegląd wizualny
- [ ] T37 Tłumaczenia
- [ ] T36 Weryfikacja końcowa

Odstępstwa i znane problemy:

- Agent 1: małe polskie litery mapuje `DmdFont::glyphKey` na wielkie (zamiast osobnych glifów); akcenty na 3x5 są drobne.
- Agent 1: `LIGHTHOUSE_ROOT` zastępuje argument wiersza poleceń jako podmiana głównego QML (Debug).
- Agent 1: teksty `draft` (T03) czekają na T33; `src/CMakeLists.txt` zawiera też cudzą linijkę `dmd/chase.dmd`, zacommitowaną razem z zasobami.
- Agent 1: `flipper_up/down`, `launch`, `ball_lost` nadpisane nową normalizacją -3 dBFS; `APP_NAME` zmienia nazwę AppImage i DN nowego keystore (pakiet Androida bez zmian).
- Agent 1: `doc/latarnik/` pozostaje nieskomitowane (plik planu, nie wchodzi do commitów zadań).
- Agent 2, T10: moduł QML `QtQuick.Shapes` nie jest zainstalowany na tym desktopie (jest tylko `libQt6QuickShapes`, bez wtyczki QML), więc `LightPool` rysuje `image://glow/<rrggbb>/<procent>` (`GlowImageProvider`, radialny gradient w C++) i żaden plik QML nie może importować Shapes; `Insert` ma `insertState` zamiast `state` (kolizja z `Item.state`); `ColoredSvgProvider` jest kompilowany wprost z `libs/cpp/qmlutils` i rejestrowany w `Pinball 1.0`; `Decal` ma `cx`/`cy` (środek) i `inWorld` (domyślnie true, odwraca oś y); lista symboli dla `SymbolSheet` to kontekstowa właściwość `symbolNames` z harnessu; `Theme.qml` powstał już w T10 (z `qmldir` w `src/qml/game/`).
- Agent 2, T11: 66 symboli wygenerował skrypt `tmp/make_symbols.py` (poza gitem), a `SymbolSheet` przyjmuje argumenty `kolumny,przesunięcie,liczba`; `carabiner` czyta się słabo (wygląda jak D z łukiem), do przeglądu w T35.
- Agent 2, T12: `lightOn(n)` pyta o światło, `lightFloor(n)` zapala je, a zamiast `lightLit` jest `litCount()`; `QuestState(settingsPath)` przyjmuje ścieżkę INI do testów, a `loadData(floors, texts)` wczytuje dane i zapis; `nextStep` zwraca pierwszy niewykonany krok z spełnionymi wymaganiami (mapa `id`, `produces`, `hint`, `element`); dodatkowo `floorInfo(n)`, `satisfied("flaga" lub "licznik>=k")`, `floorCount`, `save()`; `devGrant` rozumie `items`, `lit.N`, `stairs.N`, `done.N`, `finale` albo dowolny warunek i działa tylko w Debug; dane z T03 nie wymagały poprawek, a limit tekstu (≤120 znaków, `short` ≤40) sprawdza `tst_storydata` do czasu paginacji z T13.
- Agent 2, T13: font `5x7` ma prawdziwe małe litery a–z i ąćęłńóśźż (wysokość 7, mała litera 5 wierszy, ogonki ą/ę przesunięte o wiersz w górę), a `3x5` i `8x8` nadal mapują małe na wielkie; `DmdFont::wrap`/`paginate` i `DotMatrixDisplay.paginate(text, font, widthDots, lines)` (strona to wiersze rozdzielone `\n`); `Narrator` to singleton QML (`qmldir`, jak `Theme`), któremu `LighthouseGame` ustawia `Narrator.panel` (to ustawia też tło `status.dmd`) i `Narrator.setStatus(floorName, score)`; poza zapisanymi funkcjami są `sayOnce`, `reset()`, sygnał `finished(textId)` i `cutscene(name, textId)`; `say` używa `short`, gdy tekst już widziano; strona z ikoną ma tekst od x=34 i szerokość 92; ikony (15 plików, `mug kettle cat radio page bell ship matches key kerosene rope logbook wick oilcan lamp`) i sceny `intro`, `light_on`, `status` powstały skryptem `tmp/make_icons.py`/`tmp/make_scenes.py` (poza gitem) i są szkicem dla agenta 3; `tst_storydata` liczy strony (≤3, `short` ≤1) i sprawdza, że ikony i sceny z tekstów istnieją; `tools/NarratorSheet.qml` renderuje `say|beat|flash|meter|cutscene` do zrzutu.
- Agent 2, po przeglądzie opus-kestrel (T10–T12): piętro 10 ma w `done` także `f10.ship>=6`, `add` nigdy nie obniża licznika, `nextStep` wybiera najpierw kroki, od których zależą Schody i `done` (opcjonalne dopiero potem), testy sprawdzają zapis z opóźnieniem i w destruktorze oraz typ produktów kroków; uwagi 2 (`tableScale` z jednego źródła) i 3 (wycięcie w `Darkness` przez tryb `hole` dostawcy obrazów) wchodzą w T14.
- Agent 2, T14 (commit `5876f2f`): `Theme.tableScale` zapisuje `FloorStage` (jedno źródło skali), a dostawca `glow` ma tryb `hole/<rrggbb>/<procent>`; `Floor` ma właściwość `info` zamiast `data` (`Item.data` jest zarezerwowane); przejście pięter robi migawkę przez `grabToImage` do `Image` zamiast `ShaderEffectSource` (ten renderował pusto); komponenty gry mają wpisy w `qmldir`; `GameSound.play(nazwa)` i `GameHaptics.play(nazwa)`/`pattern` mają rejestr nazw (43 dźwięki), `Floor.reportHit(id)` jest dla elementów; `tools/CoreCheck.qml` przechodzi całą pętlę (attract, wachta, start, światło, schody, spadek włazem, utrata kulek, rekord).
- Agent 2, T15 (commit `3420ecc`): `TapSensor` jest singletonem w module `Pinball` (jak `GameSound`), a nie `App`, bo elementy kit i tak importują `Pinball`; czułość i włączenie czujnika to `GameSettings.tapSensitivity`/`tapEnabled` (zapisywane, `main.cpp` przekazuje je do czujnika), `GameHaptics` przed każdym efektem woła `suppress(czas efektu + 100 ms)`; stuknięcie `tapped(side)` daje impuls klapki 180 ms, a przy kulce na sprężynie ciągnie sprężynę 320 ms i puszcza z mocą 70% (krótszy naciąg nie wystrzeliwał kulki); `DevPanel` pokazuje stan czujnika, ma przyciski REC/SENS/TAP/NIGHT i klawisz `T`, a panel otwiera też przytrzymanie lewego górnego rogu przez 2 s (tylko Debug); Android nie był jeszcze budowany (to T21).
- Agent 2, po przeglądzie T30 (commit `c15d5ad`): `BallManager.watching` wiąże się z `physics.running`, odpływ w `finale` i `epilog` zwraca kulkę pod flippery, kulki mają `kind` (`yarn` nie liczy się jako kulka główna, jej odpływ i `travel` mówią `reward.yarn.gone`), `GameFlow` używa `balls.inLane`, a klawisze A/D i stuknięcia też przewijają `beat`.
- Agent 2, T16 (commit `c4eac05`): `Bumper`, `Spinner`, `KickoutHole` i `Rollover` same wołają `floor.points`, `reportHit` i `GameSound.play(soundName)`, rejestrują się z `questId` i mają `simulateHit()`, więc piętro nie powinno dodatkowo łączyć ich sygnałów z punktami; `KickoutHole` ma `locked`/`lockedTouched`, `holdWhile`, `active`, `symbol`, a `Bumper` `soft` i `symbol`; kolory wzięte z `Theme`, a `tools/ElementCheck.qml` sprawdza trafienia, trzymanie i blokadę.

### Instrukcja testu na telefonie (T21)

APK: `tmp/apk/latarnik-debug.apk` (build debug, ma `DevPanel`). Pakiet:
`com.box2dqml.pinball`.

1. Instalacja z katalogu projektu: `adb install -r tmp/apk/latarnik-debug.apk`.
2. Panel deweloperski: przytrzymać lewy górny róg ekranu przez 2 s. Panel
   pokazuje fps, piętro, fazę, liczbę kulek, stan czujnika stukania (Hz,
   czułość, ON/OFF, REC) i przyciski: REC/STOP, SENS −/+, TAP ON/OFF, NIGHT
   (reset nocy), NUDGE. Ponowne przytrzymanie chowa panel.
3. Skoki między piętrami: klawisze 1–0 (tylko z klawiatury). Panel na telefonie
   ich nie ma, więc piętra grać po kolei.
4. Checklista na każdym piętrze (1–10):
   - tekst DMD czytelny, bez `?` w miejsce polskich znaków, mieści się na stronie;
   - każdy element reaguje na kulkę, punkty rosną, dźwięk i wibracja są;
   - symbole pod elementami widoczne w stanie ciemnym i zapalonym;
   - kulka nie utyka w ramie i nie znika na stole;
   - przejście na sąsiednie piętro działa i zapisuje postęp.
5. Nagranie stukania (T31): w panelu wcisnąć REC (albo klawisz `T`), wykonać
   nagranie, wcisnąć STOP. Kolejność: 20 stuknięć w lewy bok, 20 w prawy bok,
   20 dotknięć ekranu (bez stukania), 30 s chodzenia z telefonem w kieszeni.
   Każde nagranie to osobny plik CSV, więc po każdym kroku zrobić STOP i REC.
   Nie stukać podczas przechodzenia między krokami.
6. Pobranie CSV przez `adb` (plik w katalogu danych aplikacji, `AppDataLocation`):
   - lista: `adb shell run-as com.box2dqml.pinball ls files`
   - kopia: `adb exec-out run-as com.box2dqml.pinball cat files/tap-NAZWA.csv > src/tests/data/tap/left.csv`
   - nazwy docelowe: `left.csv`, `right.csv`, `touch.csv`, `walk.csv`.
   `run-as` działa tylko dla buildu debug.
7. Uwagi zapisać w `doc/latarnik/uwagi-testera.md` (co trudne, co nieczytelne,
   co klatkuje, jak działa stukanie, które teksty za szybkie).
8. `doc/latarnik/` jest nieśledzone w git: nie commitować tego katalogu.
