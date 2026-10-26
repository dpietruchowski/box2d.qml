# Latarnik — architektura

Jak zbudować grę z [gra.md](gra.md) na istniejącym kodzie. Zadania:
[zadania.md](zadania.md). Dokument opisuje kontrakty (typy, właściwości,
sygnały, dane), a nie kod. Nazwy typów i plików są wiążące; szczegóły
wewnętrzne zostają do decyzji implementującego, jeśli nie łamią kontraktu.

## Punkt wyjścia (co już jest)

- `lib/` — wrapper Box2D v3 dla QML: `World` (`running`, `stepsPerTick`,
  `timeStep`, `step()`), `Body` (Static/Kinematic/Dynamic, sygnały
  `beginContact`, `endContact`, `hit`), kształty z `fillColor`/`strokeColor`.
  Świat jest odwrócony (`yScale: -1`): y rośnie w górę, tekst i obrazki w
  świecie trzeba odwracać z powrotem.
- `dmd/` — `DotMatrixDisplay` (`show`, `showText`, `enqueue`, `clear`,
  priorytety, `background`, `variables`), format `.dmd` z klatkami i tekstem,
  `dmdcheck --png/--sheet`, testy Qt Test. Fonty 3x5/5x7/8x8 mają tylko ASCII.
  Glify są w `QHash<uint, …>`, więc polskie znaki to dane w plikach fontów
  plus mapowanie małych liter na wielkie.
- `src/qml/` — komponenty stołu: `Ball`, `Bumper`, `DropTarget`,
  `KickoutHole`, `Rollover`, `Spinner`, `Gate`, `Wall`, `CurvedRamp`,
  `Magnet`, `Plunger`, `Flipper`, `Slingshot`, `Pivot`, `TableFrame`, trzy
  sekcje i `PinballGame.qml` (stos sekcji, kamera, jedna kulka).
- `src/src/` — `GameSettings` (QSettings), `GameHaptics` (efekty z
  `libs/cpp/platform/haptics.h`), `GameSound` (SoundPool na Androidzie, Qt
  Multimedia na desktopie, stałe metody).
- `main.cpp`: w Debug na desktopie pierwszy argument może podmienić główny
  plik QML (harness), live reload przez `mainLoader`.
- Desktop: systemowe Qt 6.4.2, **bez Qt Sensors**. Qt Svg jest tylko w
  runtime (`libQt6Svg`, wtyczka `imageformats/libqsvg.so`), bez pakietu CMake,
  więc `Image` z SVG działa, ale `Qt6::Svg` trzeba szukać jako
  `OPTIONAL_COMPONENTS`. Android: Qt 6.10.3 w obrazie Dockera
  `stateoftheartio/qt6:6.10-android-aqt`. Kod musi działać na obu, bez
  `#if QT_VERSION`, bez shaderów i bez `MultiEffect`. Dostępne: Qt Quick,
  **Qt Quick Shapes** (z `RadialGradient`), `ShaderEffectSource` (bez
  własnych shaderów).

## Decyzje architektoniczne

1. **[zmiana właściciela] Fizyczny stos pięter, bez teleportu.** Piętra
   leżą jedno nad drugim w jednym świecie (piętro N ma przesunięcie
   y = N × wysokość piętra). W świecie są naraz najwyżej trzy piętra: bieżące,
   wyższe i niższe (Loadery dociągane i zwalniane w tle). Kulka fizycznie
   przejeżdża: wylot Schodów u góry piętra N przechodzi w pas wejścia na dole
   boku piętra N+1, a odpływ między flipperami piętra N+1 jest dokładnie nad
   włazem piętra N. Kamera płynnie podąża za kulką w czasie przejazdu i
   osiada na nowym piętrze. Bez pauzy, bez zrzutu. Piętro nadal ma lokalne
   współrzędne (offset w `FloorStage`) i nadal odtwarza się z `Quest`.
   Ciała pięter innych niż bieżące i to, do którego kulka właśnie jedzie, są
   wyłączone (`active: false`), żeby nie kosztowały. Przelot przez ukończone
   piętro: w jego pasie wejścia stoi „winda” (krótki kicker), który pcha
   kulkę dalej w górę bez zatrzymania.
2. **Stan gry oddzielony od piętra.** Całą trwałą prawdę trzyma C++
   `QuestState` (singleton QML `Quest`). Plik piętra jest bezstanowym widokiem:
   po wczytaniu odtwarza się z `Quest` (zbite tabliczki, zapalone litery,
   światło). Dzięki temu Loader może niszczyć piętra bez utraty postępu.
3. **Reguły w danych, mechanika w QML.** `src/story/floors.json` opisuje
   kroki, warunki Schodów i ukończenia, przedmioty i podpowiedzi. Pliki
   `FloorNN*.qml` implementują mechanikę i ustawiają flagi. Test C++ waliduje
   dane: spójność id, osiągalność finału, brak zakleszczeń.
4. **Wszystko jest flagą.** Przedmioty (`item.*`), światła (`light.N`) i kroki
   (`fN.*`) to flagi tekstowe. Liczniki to osobna mapa `nazwa → int`. Jeden
   mechanizm zapisu, jeden mechanizm warunków.
5. **DMD jest narratorem.** `Narrator.qml` jest jedynym miejscem, które mówi
   do panelu. Piętra emitują `say(textId)` albo wołają `Narrator.beat(textId)`.
   Teksty są w singletonie `Story.qml` (przez `qsTr`), nigdy w plikach pięter.
6. **Symbole SVG renderuje wtyczka Qt Svg, jak w `libs`.** `Decal.qml` używa
   `ColoredSvgProvider` z `libs/cpp/qmlutils` (podmiana `currentColor`,
   data-URL) i zwykłego `Image`. Bez własnego parsera SVG: pełne SVG Tiny 1.2,
   więc symbole mogą mieć kilka kolorów, przezroczystości i gradienty.
   Kolor zmienia się rzadko (warstwy `Insert` mają stałe kolory, animowana jest
   tylko `opacity`), więc nowy data-URL przy zmianie koloru nie kosztuje.
   Wtyczka jest na desktopie i w APK (dołączana przez linkowanie `Qt6::Svg`).
7. **Akcelerometr przez JNI, nie Qt Sensors.** Qt Sensors nie ma na
   desktopie, a w obrazie Androida nie jest pewny. Własny most Java
   `SensorManager` → JNI → `TapSensor` (C++), a algorytm w czystej klasie
   `TapFilter`, testowanej na nagranych przebiegach.
8. **Wiele kulek od początku.** `BallManager` zarządza listą kulek. Cała
   logika (odpływ, przejścia, wkładki) dostaje konkretną kulkę w argumencie.
   Multiball jest tylko w finale, ale nic nie zakłada jednej kulki.

## Układ katalogów

| Ścieżka | Zawartość |
|---|---|
| `src/qml/game/` | `LighthouseGame.qml` (korzeń), `GameFlow.qml`, `FloorStage.qml`, `BallManager.qml`, `Narrator.qml`, `FlipperInput.qml`, `StatusStrip.qml`, `Theme.qml` (singleton), `DevPanel.qml` |
| `src/qml/kit/` | nowe elementy stołu: `Floor.qml`, `FloorFrame.qml`, `Decal.qml`, `Insert.qml`, `LightPool.qml`, `Darkness.qml`, `BallGlow.qml`, `StandupTarget.qml`, `TargetBank.qml`, `LoopLane.qml`, `ChaseLights.qml`, `Gear.qml`, `Mover.qml`, `WindGust.qml`, `LightningFlash.qml`, `Beam.qml` |
| `src/qml/` | istniejące komponenty zostają na miejscu i dostają rozszerzenia |
| `src/qml/floors/` | `Floor01GroundFloor.qml` … `Floor10Lantern.qml` |
| `src/qml/tools/` | `SymbolSheet.qml`, `ShotTest.qml`, `QuestWalk.qml`, `FloorShot.qml` (tylko Debug, desktop) |
| `src/symbols/` | `*.svg` → `qrc:/symbols/` |
| `src/dmd/story/` | sceny i obrazki fabuły `.dmd` → `qrc:/dmd/story/` |
| `src/story/` | `floors.json` → `qrc:/story/` |
| `src/i18n/` | `pinball_<kod>.ts` → `qrc:/i18n/pinball_<kod>.qm` |
| `src/src/` | `queststate.*`, `tapfilter.*`, `tapsensor.*` + istniejące |
| `android/src/…` | most Java akcelerometru (pakiet zgodny z `ANDROID_PACKAGE`) |
| `src/tests/` | `tst_queststate`, `tst_storydata`, `tst_symbols`, `tst_tapfilter` (desktop, Qt Test, jak `dmd/tests`) |

Stare `PinballGame.qml`, `PinballDemo.qml`, `Section*.qml` i `TableFrame.qml`
zostają usunięte, gdy Latarnik zastąpi je w `main.qml` (zadanie T14).
Logika `TableFrame` przechodzi do `FloorFrame`.

## Współrzędne piętra

- Piętro: 440×880 px świata, środek w (0,0), x ∈ [-220, 220], y ∈ [-440, 440],
  y w górę. `pixelsPerMeter: 100`, `gravity (0,-12)`, `stepsPerTick: 4` bez zmian.
- Strefy zarezerwowane przez `FloorFrame` (piętro nie stawia tam elementów):
  - y < -230: flippery, proce, prowadnice, odpływ,
  - pas wejścia: |x| > 175, y < -110 po stronie `entrySide`,
  - Schody: górny róg po stronie `stairsSide`, |x| > 120, y > 300,
  - właz: |x| < 40, y > 400.
- Pole gry piętra: y ∈ [-220, 390].

## Komponenty rdzenia

### `QuestState` (C++, singleton QML `Quest`)

Ładuje `qrc:/story/floors.json` przy starcie, wczytuje zapis z `QSettings`
(klucz `lighthouse/state`, JSON z polem `version`) i zapisuje z opóźnieniem
500 ms po każdej zmianie oraz przy przejściu aplikacji w tło.

| Członek | Opis |
|---|---|
| `has(flag)`, `set(flag)`, `clear(flag)` | flagi; `set` emituje `flagSet(flag)` tylko przy zmianie |
| `count(name)`, `add(name, delta, max)` | liczniki z górnym limitem; zwraca nową wartość; `counterChanged(name, value)` |
| `itemState(id)` | `"none" / "held" / "used"`; `give(id)` ustawia `item.<id>`, `use(id)` ustawia `used.<id>` |
| `lightOn(n)`, `lightFloor(n)` | skróty dla `light.N`; `lightLit(n)` |
| `stairsOpen(n)`, `floorDone(n)` | wyliczane z reguł w `floors.json`; `stairsOpened(n)` emitowane raz |
| `nextStopUp(n)` | pierwsze piętro > n, które nie jest ukończone (najwyżej 10) |
| `nextStep(n)` | pierwszy niespełniony krok piętra (do podpowiedzi i migania wkładek) |
| `seen(textId)`, `markSeen(textId)` | przeczytane teksty |
| `visited(n)`, `markVisited(n)` | do wstępów pięter |
| `finaleDone`, `highScore` | właściwości |
| `resetNight()`, `devGrant(flag)` | reset; skróty tylko w Debug |
| sygnał `changed()` | dowolna zmiana (do odświeżania wiązań) |

Wiązania w QML odwołują się do `Quest.revision` (int rosnący przy każdej
zmianie), żeby wyrażenia typu `Quest.revision, Quest.has("item.matches")`
przeliczały się bez osobnych sygnałów na każdą flagę.

### Dane: `floors.json`

Tablica 10 pięter. Pola piętra:

| Pole | Typ | Opis |
|---|---|---|
| `index` | int | 1..10 |
| `id` | string | `ground`, `storeroom`, … |
| `name` | string | nazwa na DMD (`Parter`, `Magazyn`, …) |
| `intro` | textId | wstęp piętra |
| `entrySide`, `stairsSide` | -1/1/0 | strony zgodnie z gra.md (parter: wejście 0, wyrzutnia) |
| `steps` | lista | kroki w kolejności sugerowanej graczowi |
| `stairs` | lista warunków | wszystkie muszą być spełnione |
| `done` | lista warunków | warunek ukończenia (przelot) |
| `theme` | string | klucz palety w `Theme` |

Warunek to flaga (`"light.2"`) albo licznik z progiem (`"f7.compass>=4"`). Krok:
`id`, `produces` (flaga lub licznik), `requires` (warunki), `hint` (textId),
`element` (questId elementu na stole, do wkładek i `ShotTest`).

### Teksty: singleton `Story.qml`

Mapa `textId → { text, short?, goal?, icon?, cutscene? }` w
`src/qml/game/Story.qml` (`Story.text(id)`) oraz nazwy pięter
(`Story.floorName(n)`). Teksty dla gracza są w `qsTr()`, kontekst `Story`;
`icon` to nazwa obrazka 32×32 w `qrc:/dmd/story/icons/`, `cutscene` to scena
pełnego panelu. Konwencja id: `f3.intro`, `f3.mug`, `f3.hint.stove`,
`f4.lock.key`, `finale.ship`, `epilog.1`. Limity: `text` ≤ 3 strony po
podziale (praktycznie ≤ 120 znaków), `short` ≤ 1 strona, `goal` 1 linia.
Limity obowiązują w każdym języku; pilnuje ich `tst_storydata`.

### Języki

Język źródłowy to polski. Tłumaczenia to zwykły mechanizm Qt: `qsTr()` w QML,
`src/i18n/pinball_<kod>.ts` (de, en, es, fr, id, it, pt, ru, tr), `.qm`
budowane przez `qt_add_translations` i wkładane do `qrc:/i18n/`. Po dodaniu
lub zmianie tekstu: `lupdate -no-obsolete -locations none -source-language pl
src/qml/main.qml src/qml/game src/qml/kit src/qml/floors -ts src/i18n/*.ts`,
potem tłumaczenie w Qt Linguist. `GameLanguage` (C++) ładuje `QTranslator`,
ustawia `QLocale` i woła `QQmlEngine::retranslate()`, więc język zmienia się
bez restartu. Napisy wielkimi literami przez `GameLanguage.upper()` (tureckie
i→İ). Wybór zapisuje `GameSettings.language`; pusty oznacza pierwsze
uruchomienie i ekran wyboru języka (`SettingsScreen.qml`, `firstRun`).
Fonty DMD mają łacinę zachodnio- i środkowoeuropejską, turecką i cyrylicę;
brakujący znak z akcentem rysuje się jako litera bazowa (rozkład NFD).
Języki pisane innym pismem (CJK, hindi, arabski) nie zmieszczą się w matrycy
5×7 i nie są obsługiwane.

### Gra jedną ręką

Opcja `GameSettings.oneHandEnabled` (domyślnie wyłączona) zmienia dotyk
w `FlipperInput.qml`: dotknięcie w dowolnym miejscu podnosi flipper po stronie
najniższej piłki, a gdy piłka jest w pasie ±20 od środka, oba. W wyrzutni
dotyk dalej naciąga sprężynę. Klawiatura i stukanie w telefon działają jak
wcześniej.

### `GameFlow.qml`

Maszyna stanów gry, jedyne miejsce, które przesuwa kulki między piętrami.

| Stan | Wejście | Wyjście |
|---|---|---|
| `attract` | start aplikacji, koniec wachty | dotknięcie → `launch` |
| `launch` | nowa kulka na wyrzutni parteru | wyrzut → `play` |
| `play` | normalna gra | odpływ, Schody, scena |
| `transition` | `climb(ball)` / `fall(ball)` | koniec animacji → `intro` albo `play` |
| `intro` | pierwsze wejście na piętro | koniec tekstu → `play` |
| `finale` | zapłon wielkiej lampy | ocalenie statku → `epilog` |
| `epilog` | — | koniec → `play` w trybie „spokojna noc” |

Właściwości: `floor` (bieżące), `ballsLeft`, `ballSaveUntil` (ms zegara gry),
`kettleCharge` (bool), `nightMode` (po finale). Funkcje: `climb(ball)`,
`fall(ball)`, `drain(ball)`, `startShift()`, `newBall()`.

Reguły:

- `climb`: cel = `Quest.nextStopUp(floor)`; mijane piętra wstawiają nazwę do
  DMD (`Narrator.flash(name)`, 600 ms każde). Na nowym piętrze kulka startuje w
  pasie wejścia z prędkością `FloorFrame.boostSpeed`. Jeśli `kettleCharge`,
  włącza ochronę 10 s i zeruje ładunek.
- `drain`: aktywna ochrona → kulka wraca na stół (wyrzut w górę spod flipperów),
  DMD mówi tekst ochrony. Multiball i więcej niż jedna kulka → kulka znika. W
  przeciwnym razie `fall`, a na parterze utrata kulki.
- `fall`: piętro niżej, kulka wpada przez właz: pozycja (losowe x ∈ [-20, 20],
  410), prędkość (0, -150).
- Utrata ostatniej kulki → tekst „Latarnik przysiada…” → `attract`; dotknięcie
  daje nową wachtę z 3 kulkami.
- Przejście nie rusza się, gdy `Narrator.blocking` — czeka.

### `FloorStage.qml`

Zawiera `World`, trzy sloty `Loader` (niższe, bieżące, wyższe; każdy z
przesunięciem y swojego piętra), `BallManager` (kulki są dziećmi świata, poza
Loaderami) i warstwę efektów. `camera` to przesunięcie widoku; w spoczynku
pokazuje bieżące piętro.

Przejście (decyzja 1, bez teleportu): czujnik na granicy pięter (górna
krawędź wylotu Schodów / dolna krawędź odpływu) zmienia `currentFloor`, gdy
kulka go przetnie. Kamera w czasie przejazdu śledzi kulkę (y kulki z
ograniczeniem do sąsiednich pięter), a po wejściu na nowe piętro osiada na
nim (~300 ms, `Easing.OutCubic`). Po osiadnięciu sloty się przesuwają:
dalsze piętro zwalnia się, nowe sąsiednie ładuje (`Loader.asynchronous`,
gotowe zanim kulka do niego dojedzie). Spadek z parteru do piwnicy to utrata
kulki. Przy kilku kulkach kamera trzyma się kulki głównej, a pozostałe
kulki, które opuszczą piętro, znikają (kłębek, multiball).

Pas Schodów i pas wejścia muszą mieć ciągłą geometrię przez granicę pięter
(ta sama szerokość i x), a odpływ piętra N+1 musi trafiać we właz piętra N.
`FloorFrame` to gwarantuje dla wszystkich pięter.

### `BallManager.qml`

`balls` (lista), `count`, `spawn(pos, vel)` → kulka, `remove(ball)`,
`removeAllExcept(ball)`. Na każdą kulkę: strażnik ucieczki ze stołu (poza
granicami → `GameFlow.drain`) i trącanie kulki, która stoi 2,5 s (logika z
`PinballGame`). Kulka ma `BallGlow` (poświata latarki, widoczna, gdy piętro
jest ciemne).

### `FloorFrame.qml` (zastępuje `TableFrame`)

Ściany, proce, prowadnice, flippery (jak teraz) oraz:

| Właściwość / sygnał | Opis |
|---|---|
| `entrySide` | -1/1: pas wejścia z boosterem i klapką (logika z `upLaneSide`); 0: brak |
| `plungerLane` | tylko parter: pas wyrzutni i `Plunger` |
| `stairsSide`, `stairsOpen` | otwarty róg z pasem Schodów; zamknięty, gdy `stairsOpen` false (ściana/zasuwa), symbol schodów namalowany w pasie, wkładka miga przy pierwszym otwarciu |
| `entryPoint`, `hatchPoint` | punkty, w których `GameFlow` stawia kulkę |
| sygnał `drained(ball)` | czujnik pod flipperami (y ≈ -470, |x| < 60) |
| sygnał `climbed(ball)` | czujnik na końcu pasa Schodów |
| `theme` | paleta z `Theme` |

Odpływ to szczelina między flipperami bez klapek: w teleporcie nie ma piętra
poniżej w tym samym świecie.

### `Floor.qml` (baza każdego piętra)

`FloorNN*.qml` jest `Floor { … }`. Właściwości: `index`, `data` (wpis
z `floors.json` przez `Quest`), `lit` (wiązanie do `Quest.lightOn(index)`),
`frame` (alias `FloorFrame`), `lampPosition` (środek kręgu światła).
Sygnały/funkcje:

- `say(textId)`, `beat(textId)` → `Narrator`,
- `points(n, pos)`, `sound(name)`, `haptic(name)` → wspólne sprzężenie,
- `reportHit(questId)` — każdy element związany z krokiem woła to przy
  trafieniu (dla `ShotTest`),
- `elements` — mapa `questId → element`, żeby `QuestWalk` mógł wywołać
  trafienie bez fizyki (każdy element ma `simulateHit()`),
- automatyczny timer podpowiedzi 45 s bez zmiany `Quest.revision`.

Piętro zawiera `Darkness` i `LightPool` związane z `lit`.

### `Narrator.qml`

Jedyny pisarz na DMD. Panel ma 128×32 punkty.

| Funkcja | Opis |
|---|---|
| `say(textId)` | zdanie, nieblokujące, priorytet 1 |
| `beat(textId)` | blokujące: `blocking = true` do końca ostatniej strony albo przewinięcia |
| `intro(floorIndex)` | blokujące, tylko gdy `!Quest.visited` |
| `meter(label, value, max)` | pasek; scena budowana jako tekst DMD z klatką 1-wierszową |
| `flash(text)` | nazwa piętra przy przelocie, 600 ms |
| `cutscene(name)` | scena `.dmd` pełnego panelu, potem opcjonalny tekst |
| `skip()` | następna strona (dotknięcie albo flipper podczas `blocking`) |

Podział na strony: nowa metoda w bibliotece DMD,
`DotMatrixDisplay.paginate(text, font, widthDots, lines)` → lista stron,
łamanie po słowach według szerokości glifów (`DmdFont`), małe litery liczone
jak wielkie. Strona trwa `clamp(900 + 45 ms × znaki, 1600, 4500)`, w
`beat` ×1,5 i z przewijaniem. Strona z ikoną ma 96 kolumn tekstu po
prawej. Scena strony powstaje jako tekst w formacie DMD (`show` przyjmuje
tekst inline) z dwiema warstwami `text` i opcjonalnym `include` ikony.

Tło panelu: `qrc:/dmd/story/status.dmd` ze zmiennymi `floorName`, `score`.

### `KickoutHole` (rozszerzenie)

Nowe: `locked` (kulka przejeżdża bez złapania, emituje `lockedTouched()`),
`holdWhile` (bool; po upływie `holdMs` trzyma dalej, dopóki prawda), `active`
(gdy false, nie łapie), `questId`, `symbol`, `insertState`. Wyrzut bez zmian.
Sceny w dziurkach: `holdWhile: Narrator.blocking`.

### `FlipperInput.qml`

Łączy klawisze, dotyk (lewa/prawa połowa, przytrzymanie = trzymanie flippera,
jak teraz) i stukanie (`TapSensor.tapped(side)` → impuls flippera 180 ms).
Wyjście: `leftActive`, `rightActive`, `plungerPull/Release` (dotyk na parterze
w pasie wyrzutni jak teraz; stuknięcie przy kulce na wyrzutni = wyrzut z mocą
70%). Podczas `Narrator.blocking` każde wejście woła `Narrator.skip()`.

### `TapFilter` i `TapSensor` (C++)

- `TapFilter` (czysta klasa, bez Qt Quick): `feed(timestampNs, ax, ay, az)` →
  zdarzenie `None/Left/Right`. Filtr górnoprzepustowy (~5 Hz) usuwa grawitację;
  stuknięcie = szczyt |ax_hp| > próg w oknie ≤ 40 ms, przy którym |ax_hp|
  dominuje nad |ay_hp| i |az_hp| (odrzuca dotknięcia ekranu i chodzenie);
  okres refrakcji 150 ms; okna wyciszenia `suppress(untilNs)` na czas własnej
  haptyki + 100 ms. Znak osi ustala się z nagrań (stuknięcie w lewy bok pcha
  telefon w prawo, ale to trzeba potwierdzić). Parametry: `threshold`
  (domyślnie 3,0 m/s², czułość 1,5–6), `refractoryMs`, `windowMs`.
- `TapSensor` (singleton QML): `available`, `enabled`, `sampleRate`
  (zmierzona), `sensitivity`, sygnał `tapped(int side)`, `recording` (Debug:
  zapis CSV `t,ax,ay,az` do katalogu danych aplikacji). Android: klasa Java
  rejestruje `TYPE_ACCELEROMETER` z `SENSOR_DELAY_FASTEST` i przekazuje
  próbki przez JNI; wyrejestrowanie przy przejściu aplikacji w tło. Poniżej
  100 Hz stukanie się wyłącza (`available = false`) i zostaje dotyk. Desktop:
  `available = false`.
- `GameHaptics` przed każdym efektem woła `TapSensor.suppress(...)`.
- Potrząśnięcie (gra.md, „Potrząśnięcie stołem”): `ShakeDetector` (czysta
  klasa jak `TapFilter`) na tych samych próbkach: szczyt |a_hp| w płaszczyźnie
  xy > `shakeThreshold` (domyślnie 12 m/s², wyraźnie powyżej stuknięcia)
  trwający ≥ 60 ms, refrakcja 800 ms; wynik: kierunek (dx, dy) znormalizowany.
  `TapSensor` emituje `shaken(real dx, real dy)`. Stuknięcie i potrząśnięcie
  się wykluczają (w oknie potrząśnięcia nie ma `tapped`). Gra:
  `BallManager.nudge(dx, dy)` daje każdej kulce na piętrze impuls
  (`nudgePower`), a `stillMs > 5000` poza dziurką/wyrzutnią/sceną daje
  automatyczny podskok w górę.

### `Decal.qml` (SVG przez `ColoredSvgProvider`)

Budowanie: `ColoredSvgProvider` (`libs/cpp/qmlutils/coloredsvgprovider.*`)
wchodzi do celu aplikacji i jest rejestrowany jako typ QML. CMake:
`find_package(Qt6 OPTIONAL_COMPONENTS Svg)` i `if(TARGET Qt6::Svg)` linkuje
`Qt6::Svg`, żeby androiddeployqt dołączył wtyczkę `qsvg` do APK (na desktopie
wtyczka systemowa ładuje się sama). Weryfikacja w APK: `unzip -l` pokazuje
`libplugins_imageformats_qsvg_*.so`.

`Decal.qml` (Item): `symbol` (nazwa pliku bez `.svg`), `size` (px świata),
`color`, `rotation`, `opacity`. W środku `Image` ze źródłem z
`ColoredSvgProvider` (`icon: "qrc:/symbols/" + symbol + ".svg"`, `color`,
`width`/`height` = rozmiar w pikselach ekranu), `sourceSize` = `size` × skala
stołu × `Screen.devicePixelRatio`, `smooth: true`, `mipmap: false`,
`asynchronous: false` (bez mrugania przy wczytaniu piętra). Wewnątrz świata
odwraca oś y. Zmiana skali stołu (obrót ekranu) zmienia `sourceSize`, więc
symbol rasteryzuje się ponownie i zostaje ostry. Wiele kolorów w jednym
symbolu: `currentColor` to kolor z motywu, pozostałe kolory są stałe w pliku
(tylko z palety `Theme`).

`tst_symbols` (Qt Test, bez QML): każdy plik z `src/symbols/` wczytany przez
`QImageReader` w rozmiarze 128×128 nie jest pusty i ma ≥ 3 % nieprzezroczystych
pikseli. Na maszynie bez wtyczki `qsvg` test robi `QSKIP` z komunikatem.

`Insert.qml`: symbol z wkładką. `state`: `"off" | "ready" | "lit" | "done"`.
Warstwy: `Decal` w kolorze farby (zawsze), `LightPool` (Shape z
`RadialGradient`, bursztyn → przezroczysty) i drugi `Decal` w kolorze
światła. Stany sterują tylko `opacity` dwóch górnych warstw: `ready` pulsuje
(0,35↔1, 1,2 s), `lit` 1, `done` 0,6, `off` 0. Animacje tylko `opacity`.

`StatusStrip.qml` używa tych samych `Decal` jako ikon przedmiotów i 10
małych lampek pięter.

### Wygląd stołu (`Theme.qml`, warstwy)

Kolejność warstw piętra, od spodu:

1. `FloorBase`: gradient tonu podłogi + jeden `Shape` z liniami desek/kamieni o
   niskiej kryjącości + winieta (`Shape` z `RadialGradient`, ciemne rogi).
2. `Decal`/`Insert` pod elementami (farba: `Theme.paint`, kryjącość 0,4,
   obrót z zakresu ±4° ustalony na sztywno w pliku piętra).
3. Elementy fizyczne. Kolory kształtów Box2D z tokenów `Theme`: `brass`,
   `iron`, `wood`, nakładki bumperów półprzezroczyste (alpha 0,5), żeby symbol
   był widoczny pod spodem.
4. `Darkness`: prostokąt `Theme.night` z kryjącością 0,6 → 0,08 po zapaleniu
   światła (1500 ms), z otworem: `LightPool` w `lampPosition` rośnie z 0 do
   pełnego promienia.
5. Efekty: rozbłysk trafienia (krótki `LightPool` w punkcie, 250 ms),
   `LightningFlash`, `Beam`.
6. `BallGlow` na kulce (nad `Darkness`, żeby latarka „przebijała” mrok).

`Theme` (singleton QML): `night #0E1626`, `paint #E9DCC0`, `ochre #C8A060`,
`amber #FFB547`, `brass #B08D57`, `iron #5A6270`, `wood #6B4A2E`, `sea
#2F6F73`, `spark #9FD7FF` i tabela `floors[1..10]` → `{ floorTone, accent }`
(od ciepłego drewna parteru przez chłodny kamień magazynu, ciepłą kuchnię, …,
po blachę galerii i złoto laterny). Wszystkie kolory w QML tylko z `Theme`.

### Zasady rysowania symboli (SVG)

- `viewBox="0 0 64 64"`, rysunek kreską, `stroke="currentColor"`,
  `fill="none"`; drobne akcenty `fill="currentColor"`.
- Jedna grubość kreski na symbol: 3 (dopuszczalne 2,5–4). Okrągłe końce.
- Tylko to, co renderuje Qt Svg (SVG Tiny 1.2): bez filtrów, masek, CSS i
  tekstu. Dozwolone `transform`, przezroczystość i proste gradienty, ale
  styl ma pozostać malarskim szablonem. Mieści się w marginesie 4 jednostek.
- Czytelny przy 32 px. Styl: szablon malarski ze skrzyń z lat 20., proste
  sylwetki, bez detali poniżej 3 jednostek.
- Litery w torach (N-A-F-T-A, B-E-C-Z-K-A, N-E-S-W) to osobne symbole
  `letter_X.svg` w tym samym stylu (kreska, kapitaliki szablonowe).
- Nazwa pliku = id symbolu = id przedmiotu bez `item.` (np. `kerosene.svg`).
- Weryfikacja: `SymbolSheet.qml` renderuje wszystkie symbole w trzech
  wariantach (farba na podłodze, wkładka świecąca, ikona w pasku) i zapisuje
  PNG przez harness zrzutów.

### Elementy stołu (kit)

| Typ | Kontrakt |
|---|---|
| `StandupTarget` | statyczna tabliczka; `hits`, `hitsNeeded`, `active`, `questId`, `symbol`, `insertState`; sygnał `struck()`; kropki postępu, gdy `hitsNeeded > 1` |
| `TargetBank` | rząd `DropTarget` z literami/symbolami; `letters` lub `symbols`; `persistPrefix` (stan zbicia czyta i zapisuje w `Quest`); sygnały `targetDown(i)`, `completed()` |
| `LoopLane` | dwa czujniki (wejście, wyjście) na torze pętli; przejazd = oba w kolejności w ≤ 1,5 s; `passes`, `needed`, `windowMs` (seria); `looped(count)` |
| `ChaseLights` | `count`, `periodMs`, `index`; `centerLit` |
| `Gear` | kinematyczne koło zębate (wielokąt z zębami), `running`, `angularSpeed` |
| `Mover` | kinematyczne ciało po odcinku/łuku tam i z powrotem, `speed`, `paused` |
| `WindGust` | co `minMs..maxMs` ostrzeżenie (sygnał `warning()`), po 1,5 s impuls boczny na kulki na piętrze przez 600 ms; `strength`, `enabled` |
| `LightningFlash` | losowy rozbłysk (biała warstwa 0 → 0,5 → 0 w 300 ms), grzmot 0,6–1,5 s później |
| `Beam` | obracający się wycinek światła (`Shape` z gradientem), `angle`, `width`; `covers(point)` dla celów |
| `CaptiveBall` | kanał (ściany) z uwięzioną kulką (osobne ciało, nie liczy się jako kulka gry); czujnik na końcu kanału; sygnał `rang()` przy dotarciu do końca; `questId`, `symbol` |
| `Kickback` | czujnik w torze bocznym + krótki tłok; `charged`; kulka w czujniku przy `charged` dostaje impuls w górę (`power`), `charged` → false, sygnał `fired()`; `insertState` z `charged` |
| `CatSpot` | namalowany kot (symbol `cat_sit`) z miękkim czujnikiem na piętrach 3–9; widoczny i aktywny, gdy `Quest` ma `f3.cat`; trafienie: `purr` + haptyka `purr`; sygnał `yarnRequested(point pos)` najwyżej raz na `yarnCooldownMs` (120000, licznik wspólny dla całej gry, trzymany w singletonie albo przez `Quest` licznik czasu) |
| `SequenceTargets` | N `StandupTarget` (dzieci) mrugających wzorem (`pattern`, np. kropka/kreska jako czasy); trafienie we właściwej kolejności rozwija `progress`; błąd zeruje; `completed()`; `questId`, `simulateHit()` (piętro 5, telegraf) |
| `TuningDial` | logika strojenia radia: `value` 0..100 rośnie o `stepPerSpin` przy `spin()` (z `Spinner.spun`) i wraca o `decayPerSec`; `targetMin`/`targetMax`; w zakresie → `locked` na `lockMs` (20000) i sygnał `tuned()`; co zmianę woła `Narrator.meter(label, value, 100)` z ograniczeniem częstotliwości |
| `Magnet` (rozszerz.) | `holdMs` (trzymanie w środku), `releaseAngle`, `releaseImpulse`; sygnał `released()` |
| `Bumper` (rozszerz.) | `symbol`, `soft` (sprężystość 0,8 zamiast 1,3), `soundName` |
| `Spinner` (rozszerz.) | `soundName`, `questId` |

Każdy element związany z krokiem ma `questId`, woła `floor.reportHit(questId)`
i ma `simulateHit()`.

### Nagrody po drodze (gra.md, sekcja o tej nazwie)

| Element | Kontrakt | Kto |
|---|---|---|
| `game/ChimeLadder.qml` | `step` (0..8), `windowMs: 2500`; `hit(kind)` gra `chime_<step>` i zwraca true, gdy dźwięk elementu ma być pominięty (`kind === "bumper"`); po 8 gra `chime_chord`, emituje `completed()`, zeruje `step` | agent 1 |
| `kit/SkillShot.qml` | 3 tory `Rollover` w rzędzie; `arm()` losuje `litIndex` i mruga nim; `timeoutMs: 4000`; sygnały `made()`, `missed()`; `simulateHit()` | agent 1 |
| `kit/LightWave.qml` | `origin` (punkt świata), `targets` (lista `Insert`), `durationMs: 600`; `play()` rozbłyskuje każdy cel z opóźnieniem proporcjonalnym do odległości od `origin` (tylko `opacity` nakładki) | agent 3 |
| symbol `yarn.svg`, teksty `reward.skillshot`, `reward.yarn`, `reward.yarn.gone` | jak inne symbole i teksty | agent 3 |
| integracja | `GameFlow` woła `ChimeLadder.hit` we wspólnej ścieżce trafień; `SkillShot` na parterze, `made()` → `Kickback.charged = true` + tekst; kłębek: `BallManager.spawn({ kind: "yarn", pos })`, `Ball` z `kind` pokazuje `Decal` `yarn`, ochrona 30 s, zniknięcie przy zmianie piętra; zapalenie światła: `World` z `timeStep` × 0,3 przez 300 ms, `LightWave.play()`, `FloorStage.shake(4, 200)` | agent 2 |

Dźwięki: `chime_1` … `chime_8` (gama C-dur od C6, dzwonek, < 0,6 s) i
`chime_chord` (C-E-G-C, < 1,2 s) dochodzą do `generate.py`.

### Dźwięk i haptyka

`GameSound.play(name, volume = 1)` zamiast stałych metod; rejestr nazw w
jednym miejscu C++. Stare metody znikają razem z `PinballGame`. Pliki
proceduralne z `src/sounds/generate.py` (rozszerzony), nazwy:

`wood_knock, wood_creak, bell_small, bell_ding, bong, chime_up, match_strike,
flame_whoosh, kettle_whistle, purr, squeak, metal_ding, spark, tick, clock_ring,
radio_static, radio_beep, page_turn, lock_rattle, flour_puff, rope_creak,
wind_gust, thunder, rain_iron, ship_horn, glass_wipe, gear_clank, splash,
item_get, light_on, stairs_open, ball_save, ball_lost, launch, flipper_up,
flipper_down`.

Zasady: krótkie (< 1,5 s, poza `ship_horn` i `thunder` ≤ 3 s), miękki atak,
bez trzasków, głośność znormalizowana do -3 dBFS szczytu. Dźwięki tła w
pętli (wiatr, deszcz) są poza zakresem, bo wymagają rozszerzenia `SoundPool`
w `libs` o pętlę i stop.

`GameHaptics.play(name)` z mapą na efekty `libs`: `flipper → Tick`,
`hit → Click`, `item_get → Reward`, `light_on → LevelUp`, `stairs → DoubleClick`,
`ball_lost → HeavyClick`, `finale → Mastery`, `purr → seria Tick co 120 ms ×6`.
Narastanie przy zapłonie: sekwencja efektów z timera w C++ (`pattern(lista
nazw, odstęp)`). Przed każdym efektem `TapSensor.suppress`.

### Narzędzia weryfikacji (Debug, desktop)

- **Harness zrzutów** w `main.cpp`: zmienne `LIGHTHOUSE_ROOT` (inny główny
  QML), `LIGHTHOUSE_GRAB` (ścieżka PNG), `LIGHTHOUSE_GRAB_MS` (opóźnienie,
  domyślnie 1500), `LIGHTHOUSE_ARGS` (napis przekazany do QML jako właściwość
  kontekstu `harnessArgs`). Po zrzucie aplikacja kończy pracę. Uruchamiane z
  `env QT_QPA_PLATFORM=offscreen …`. Zrzuty do `tmp/`.
- **`FloorShot.qml`**: ładuje piętro N z ustawionym stanem (`dark`, `lit`,
  `all`) przez `Quest.devGrant`, do zrzutu.
- **`QuestWalk.qml`**: dla każdego piętra przechodzi `steps` z `floors.json`,
  wołając `simulateHit()` elementów w kolejności, i sprawdza, że Schody się
  otwierają i że finał startuje. Wynik w logu, kod wyjścia ≠ 0 przy błędzie.
  Sprawdza połączenia elementów z flagami bez fizyki.
- **`ShotTest.qml`**: fizyka krokowana ręcznie (`World.running = false`,
  pętla `step()`). Dla każdego flippera i kąta wyrzutu (co 3° w zakresie
  flippera) i 3 prędkości (1500/1700/1900 px/s; motor flippera 30 rad/s na 64 px od osi daje do ok. 1900 px/s, a przy g = 1200 px/s² 900 px/s nie dosięga nawet połowy stołu) stawia kulkę na końcu flippera
  i liczy, które `questId` zostały trafione w ciągu 4 s symulacji oraz czy
  kulka utknęła. Raport markdown w `tmp/shots-floorN.md`. Kryterium: każdy
  wymagany element ≥ 10% strzałów z co najmniej jednego flippera, wejście na
  Schody ≥ 8%, zero utknięć poza dziurkami. Dla celu o małym oknie próg jest
  względny: raport podaje „ideal %” (udział strzałów, których tor paraboliczny
  bez przeszkód przechodzi przez cel z promieniem kulki i celu; dla Schodów
  przez czujnik toru) i wymaga min(10% lub 8%, połowa ideal). Cel z oknem
  poniżej 20% jest więc oceniany wg połowy swojego teoretycznego okna.
- **`DevPanel.qml`** (Debug): klawisze `1`–`0` skok na piętro, `I` wszystkie
  przedmioty, `L` światło bieżącego piętra, `S` otwórz Schody, `B` +kulka,
  `M` multiball, `R` reset nocy, `T` zapis próbek akcelerometru włącz/wyłącz.

### Testy C++ (desktop)

- `tst_queststate`: flagi, liczniki z limitem, warunki z progiem, `stairsOpen`,
  `floorDone`, `nextStopUp` (przelot), zapis i odczyt, wersja zapisu.
- `tst_storydata`: każdy `textId` z `floors.json` istnieje w `Story.qml`, w każdym
  języku teksty są przetłumaczone, mieszczą się w limitach DMD i mają glify;
  każdy warunek jest produkowany przez jakiś krok; symulacja: gracz wykonuje
  kroki wszystkich pięter po kolei, wolno mu wracać w dół; finał osiągalny;
  żaden krok nie wymaga przedmiotu z wyższego piętra niż to, na którym jest
  używany; każdy tekst mieści się w 3 stronach (paginacja z biblioteki DMD).
- `tst_symbols`: każdy plik z `src/symbols/` renderuje się przez `QImageReader`
  (opis przy `Decal.qml`).
- `tst_tapfilter`: syntetyczne przebiegi (stuknięcie lewe/prawe, dotyk ekranu,
  chodzenie, wibracja z wyciszeniem), potem nagrania z telefonu jako dane
  testowe w `src/tests/data/`.
- `dmd/tests`: polskie glify, `paginate`.

## Ryzyka

| Ryzyko | Ograniczenie |
|---|---|
| Stukanie myli się (chodzenie, haptyka, dotyk) | prototyp i nagrania wcześnie (T15), wyciszenie przy haptyce, dotyk zawsze działa równolegle |
| Częstotliwość próbkowania na Androidzie < 100 Hz | pomiar `sampleRate`, automatyczny fallback na dotyk |
| Tworzenie piętra przy przejściu klatkuje | pomiar; wstępne tworzenie sąsiedniego piętra |
| Rozmyte symbole po skalowaniu | `sourceSize` liczone z rozmiaru na ekranie × `devicePixelRatio`, nie z rozmiaru w świecie |
| Brak wtyczki `qsvg` w APK | linkowanie `Qt6::Svg` w CMake; T21 sprawdza `unzip -l` APK |
| Za dużo tekstu w trakcie gry | sceny trzymają kulkę; limity długości w teście |
| Strzały za trudne na tapnięciach (brak trzymania flippera) | `ShotTest`, większe cele, kąty prowadnic; uwagi testera |
| Długie powroty po przedmioty | przelot w górę, podpowiedzi przy podniesieniu |

## Zasady dla implementujących

- **Nic nie instalujemy**: żadnych pakietów, modułów Qt ani narzędzi. Wolno
  używać tylko modułów Qt dostępnych jednocześnie na desktopie (systemowe Qt
  6.4.2) i w obrazie Dockera Androida. Moduł, którego brakuje w jednym z nich
  (np. QML `QtQuick.Shapes` na desktopie), zastępujemy C++ albo zwykłymi
  elementami Qt Quick.
- **Bez komentarzy w kodzie**: ani jednego komentarza w C++, QML, Javie,
  CMake, Pythonie, testach, `.dmd`, `.svg` i JSON. Wyjaśnienia idą do
  dokumentów albo do opisu zadania. Istniejące komentarze w plikach, które
  przepisujesz, usuwasz.
- **Kod tylko po angielsku**: nazwy typów, plików, funkcji, zmiennych,
  właściwości, sygnałów, flag, id przedmiotów, id tekstów, id symbolów,
  dźwięków, kluczy JSON i nazw testów. Polski wolno tylko w danych pokazywanych
  graczowi (`qsTr("…")` w QML, głównie `Story.qml`) i w
  dokumentach w `doc/`. Kolumna „Symbol” w gra.md opisuje rysunek po polsku;
  plik dostaje angielską nazwę (`kettle.svg`, `stove.svg`, `letter_N.svg`).
- **Gotowość na tłumaczenia**: każdy napis dla gracza wpisany w QML idzie
  przez `qsTr()`, a w C++ przez `tr()`/`QT_TR_NOOP`. Teksty fabuły zostają
  w `texts_<lang>.json` pod stałymi id. Żadnego polskiego zdania na sztywno
  w logice gry. Wybór języka i pliki `.ts` robi T37 na końcu.
- **Symbole to nadruk na stole, nie przyciski**: jak w fizycznym stole —
  najpierw blat z nadrukiem, na nim elementy. Symbol leży pod elementem
  (warstwa `Theme.zArt`, poniżej wszystkich ciał i ich grafiki), jest
  stonowany (kolor bliski blatowi, niski kontrast w stanie `off`) i mówi,
  czym jest element, ale go nie zasłania. Elementy interaktywne (bumpery,
  cele, dziury, flippery, spinnery) są najwyraźniejsze na stole: obrys,
  światło, cień. Stany wkładki: `off` ledwie widoczny nadruk, `ready`
  delikatne pulsowanie, `lit` ciepła poświata spod spodu, nigdy jaśniejsza
  niż sam element. Rozmiar przez `Theme.symbolScale` (symbol może być
  większy niż element i wystawać spod niego); znaki kierunkowe (schody,
  chevrony) też jako nadruk/światła w blacie.
- **Symbol dokładnie pod środkiem elementu**: środek symbolu = środek
  elementu, który opisuje (bumper, cel, dziura, spinner, rollover, tor
  wejścia na schody). Bez ręcznych x/y: Decal i Insert mają `target`
  (Item) i same centrują się na nim, także gdy element się porusza.
  Jeden symbol może opisywać grupę elementów (bank celów, trójka
  bumperów, para dziur): wtedy `targets: [a, b, c]` i środek symbolu =
  środek prostokąta obejmującego grupę. Grupa ma jeden wspólny symbol,
  nie po jednym na element.
- **Gęsty stół, mało symboli**: stół ma być pełen rzeczy, w które można
  trafić, a nie obrazków. Każdy symbol leży pod elementem albo grupą;
  symbol bez elementu albo zamieniamy w element (kowadło → bumper z
  nadrukiem kowadła, rząd narzędzi → bank celów), albo usuwamy.
  **Limit: 3–4 symbole na piętro** (razem z soczewką piętra), każdy pod
  najważniejszą grupą/elementem questu piętra; pozostałe elementy bez
  nadruku. Jedyny wyjątek to oznaczenie schodów z FloorFrame (światło
  nawigacyjne). Ramy-ozdoby usuwamy.
- **Symbol = cel zestawu elementów**: każdy z 3–4 symboli piętra należy
  do zestawu elementów (np. 3 cele, 3 bumpery, rollovery + dziura) i
  leży pod jego środkiem. Postęp widać na samych elementach (trafiony cel
  świeci / opada, rollover zapala lampkę), symbol stoi zgaszony jako
  nadruk. Gdy zestaw zostanie wykonany, symbol się zapala (krótki
  błysk + dźwięk, potem stała ciepła poświata) i to jest postęp questu
  piętra. Zapalenie wszystkich symboli piętra = piętro zapalone / schody
  otwarte (wg gra.md).
- **Przyjemność z misji**: każdy element ma soczysty odzew — cel opada
  albo się zapala z kliknięciem, bumper błyska i lekko się sprężynuje,
  rollover zapala lampkę, spinner kręci się z licznikiem i dźwiękiem
  rosnącym z prędkością; bank po wykonaniu wraca z animacją. Wykonanie
  misji to mała scena: światła biegną po elementach grupy do symbolu,
  symbol błyska, dźwięk-nagroda, punkty. Postęp misji widać zawsze
  (np. 2 z 3 celów świecą).
- **Do góry tylko Schodami**: Schody są z boku (strona wg gra.md) i
  zamknięte, dopóki misje piętra nie są wykonane. Właz w suficie pośrodku
  jest wyłącznie wlotem z góry: kulka lecąca w górę nigdy przez niego nie
  przejdzie (pokrywa od spodu jest twarda), otwiera się tylko na kulkę
  spadającą z piętra wyżej.
  Minimum na piętro (poza flipperami, slingshotami i ramą): skupisko 3
  bumperów, bank 3–5 celów, spinner albo pętla/orbita, dziura (kickout),
  2–3 rollovery w górnych torach i mechanizm piętra — razem co najmniej
  12 elementów, w które kulka może trafić. Strefa nad flipperami i droga
  do schodów zostają wolne; schody ≥ 8%, cele questów ≥ 10%.
  Ręczne położenie tylko dla nadruku, który nie opisuje elementu (ramy,
  soczewka piętra, ozdoby).
- Commit po każdym zadaniu: krótki tryb rozkazujący po angielsku, bez
  prefiksów `feat:`/`fix:`, bez stopek z atrybucją.
- Kod działa na Qt 6.4.2 (desktop) i 6.10.3 (Android); bez nowych modułów Qt.
- Polecenia powłoki zgodnie z regułami z `~/.claude/CLAUDE.md` (jedno proste
  polecenie, skrypty w `tmp/`).
