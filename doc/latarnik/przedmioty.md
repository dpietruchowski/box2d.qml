# Przedmioty i mechaniki: plan przeróbki wszystkich pięter

opus-beacon, 2026-10-19. Plan zastępuje sekcję „Proponowana kolejność” z
`tableprop-plan.md`. Inwentarz sedge'a zostaje jako źródło faktów: pozycje,
`questId`, liczniki. Zasady rysowania i kolidera: `elementy-interaktywne.md`.

## Decyzje właściciela

- Beczka jest wzorem: grafika SVG ze stanami, niewidoczny kolider, lampki
  postępu i odczucie trafienia. Ma być duża, żeby łatwo trafić (2bc0267).
- Lampa to wlot: piłka do niej wjeżdża, a nie odbija się od niej.
- Mechaniki mają być różne, a nie tylko „odbij” i „rozwal”.
- Proces:
  1. Cała implementacja bez budowania.
  2. Review (beacon).
  3. Poprawki.
  4. Jedno budowanie.
  5. Weryfikacja.
  6. Poprawki.
- Wydajność mierzymy na telefonie dopiero na końcu.
- Runda 2 (uwagi.md pkt 26):
  - Na stole nie ma już symboli. `Objective` rysuje tylko strzałkę, a
    `LevelSymbol`, `Insert` i `Decal` na piętrach nie występują. Obiekt, który
    był tylko symbolem (mysz, kot, czajnik, schody, właz, wiatr), ma własne SVG.
  - Przedmiot, który wypada (klucz, zapałki, kanister, lina, dziennik), leży
    jako `PropPickup` w miejscu zebrania i znika po dotknięciu kulką. W
    `floors.json` ma własny krok z `element` wskazującym na pickup.
  - Postęp widać na obiekcie: do 3 trafień nowy obrazek na każde trafienie i
    bez kropek. Powyżej 3 duże etapy w grafice plus rząd zwykłych kropek pod
    obiektem. Bez liter na lampkach.
  - Wlot ma w SVG wyraźny ciemny otwór (#120A04, co najmniej 30 szerokości) z
    jaśniejszym obrzeżem, od strony łapek; `mouth` leży w tym otworze.
  - Rozmiar: obiekty misji bliskie beczce (68×84), o ile miejsce pozwala.
  - Krok pośredni (np. `f4.box`) liczy się jako zrobiony, gdy wszystkie kroki,
    które go potrzebują, są zrobione (`QuestState::stepComplete`).

## Mechaniki

Każdy typ poniżej to wspólny komponent z `src/qml/kit/`. Piętro go tylko
ustawia, nie pisze go od nowa.

| Typ | Komponent | Co robi piłka | Co robi przedmiot |
|---|---|---|---|
| Rozbijanie | `TableProp` | uderza N razy | zmienia stany, na końcu kolider znika |
| Licznik | `TableProp breaks: false` | uderza N razy | zapala lampki, zostaje |
| Przewracanie | `TableProp needed: 1` | uderza raz | spada, kolider znika |
| Przełącznik | `TableProp mode: "toggle"` | uderza | przełącza stan włączony/wyłączony przy każdym trafieniu |
| Kołysanie | `TableProp swing` | uderza | grafika buja się na zawieszeniu, kolider stoi |
| Widoczny w świetle | `TableProp present` | uderza tylko wtedy, gdy przedmiot jest | bez światła jest bladym cieniem bez kolidera |
| Wskaźnik | `TableProp external` (+ `parts: []`) | nic, liczy coś innego | pokazuje stan obliczony przez piętro |
| Wlot | `PropInlet` | wjeżdża do środka | trzyma, gra animację, wyrzuca |
| Zamknięte, potem otwarte | `PropInlet active` + `closedParts` | najpierw odbija się od zamknięcia | po otwarciu jest wlotem |
| Schowek (multiball) | `PropInlet keep` | wjeżdża i zostaje | podaje nową piłkę, po N schowanych wypuszcza wszystkie |
| Pchanie | `PropSlide` | uderza | przesuwa się o krok po szynie, na końcu coś odsłania |
| Przeniesienie | `PropHoist` | wjeżdża do kosza | kosz unosi piłkę torem i zrzuca ją w innym miejscu |
| Reakcja łańcuchowa | logika piętra | uderza jeden przedmiot | ten spada i uruchamia następny (`simulateHit()` z opóźnieniem) |

Zostają bez zmian: spinner, rollover, pętla, magnes, koła zębate, captive
ball, flipper dodatkowy, zwykłe bumpery i słupki.

## API komponentów (implementuje opus-tide)

Agenci od pięter piszą kod według tego API, zanim komponenty powstaną, bo
nie budujemy w trakcie. Każda zmiana API wymaga wiadomości do beacona i do
wszystkich agentów.

### Wspólne dla wszystkich obiektów

- **Właściwości:** `position`, `artWidth`, `artHeight`, `art: [..]`,
  `stageAt: [..]`, `questId`, `counter`, `needed`, `lamps`, `lampLayout`,
  `lightColor`, `floor`.
  - Znaczą to samo co w `TableProp` dzisiaj.
  - Nazwy plików w `art` są bez `.svg` i leżą w `src/art/`.
- **Rejestracja:** `Component.onCompleted: Kit.enroll(..)` i `Kit.report(..)`
  przy każdym postępie, jak w `TableProp`.
- **`simulateHit()`:** wykonuje jeden krok postępu, tak jakby piłka zrobiła
  swoje. Używają go journey.py, QuestWalk i GameBot. Dla wlotu i kosza to
  wjazd bez fizyki.
- **Sygnały:**
  - `blocked(vector2d at)` przy trafieniu, gdy `active: false`;
  - `completed()`;
  - `stageReached(int stage)`.

### `TableProp`: nowe właściwości

Wszystkie mają wartości domyślne, przy których beczka działa bez zmian.

- **`angle: real` (radiany, domyślnie 0):** obraca grafikę i `parts` wokół
  `position`. Punkty w `parts` podaje się w układzie nieobróconym.
- **`active: bool` (domyślnie true).** Przy `false` trafienie:
  - odbija piłkę i robi błysk;
  - gra `knockSound`;
  - nie dolicza postępu;
  - emituje `blocked(at)`.

  Piętro wtedy wyświetla podpowiedź, np. `sayLock`.
- **`external: int` (domyślnie -1).** Przy `>= 0` postęp wynosi
  `min(external, needed)`, a trafienie niczego nie dolicza. Sygnał
  `struck(progress, at)` nadal przychodzi, bo liczy piętro.
- **`showLamps: bool` (domyślnie true):** `false` wyłącza lampki i kropki.
- **`mode: string` (domyślnie "count").**
  - `"toggle"`: każde trafienie przełącza `on: bool`, czyli `art[0]` albo
    `art[1]`, i emituje `toggled(bool on)`.
  - Wartość `on` można ustawić z piętra, żeby zresetować przełącznik.
  - `needed` i `counter` nie mają wtedy znaczenia.
- **`swing: real` (stopnie, domyślnie 0) i `pivot: vector2d` (offset
  zawieszenia).** Przy `swing > 0` trafienie buja grafiką wokół `pivot` z
  wygasaniem przez ok. 1,5 s. Kolider stoi w miejscu.
- **`present: bool` (domyślnie true).** Przy `false` kolider jest wyłączony
  (`collidesWith: 0`), a grafika ma `opacity: 0.22`. Przejście trwa 250 ms.

### `PropInlet` (nowy, `kit/PropInlet.qml`)

Grafika i postęp działają jak w `TableProp`, z tymi samymi właściwościami
`art`/`stageAt`/`counter`/`needed`/`lamps`.

- **`mouth: vector2d`** (offset punktu chwytu od `position`) i
  **`mouthRadius: real`**: sensor, który łapie piłkę.
- **`parts: [..]`:** ścianki obiektu wokół wlotu. Piłka może wjechać tylko
  od otwartej strony.
- **`closedParts: [..]`:** zatyczka wlotu, aktywna tylko przy `active: false`.
  Wtedy obiekt jest zwykłym twardym przedmiotem. Trafienie w zatyczkę
  emituje `blocked(at)`, a trafienie zamkniętego obiektu `knocked(at)`.
- **`active: bool`:** otwarty albo zamknięty.
- **Trzymanie i wyrzut:** `holdMs` (domyślnie 900), `holdWhile: bool` (jak w
  `KickoutHole`), `ejectVelocity: vector2d`.
- **Schowek:**
  - `keep: bool` (domyślnie false) i `capacity: int`.
  - Przy `keep` piłka zostaje schowana, a komponent sam podaje nową piłkę
    do wyrzutni (BallManager `spawn`).
  - Gdy schowanych jest `capacity`, wypuszcza wszystkie po kolei co 250 ms
    z `ejectVelocity` i emituje `released()`.
  - Sygnał `stored(int count)`.
- **Inne sygnały:** `entered(int progress)`, `ejected()`.
- **Rysowanie:** grafika obiektu leży NAD piłką, więc piłka znika w środku.
  Potrzebna jest warstwa nad piłkami w `FloorStage`, np. `overlay` Item za
  `BallManager`, do którego komponent przenosi swoją grafikę. Lampki i błysk
  też idą do tej warstwy.
- **Animacja wjazdu:** piłka jest wciągana do `mouth` przez ok. 120 ms,
  potem błysk i `stageReached`, jeśli zmienił się stan.

### `PropSlide` (nowy, `kit/PropSlide.qml`)

Przedmiot na szynie, który przesuwa się po trafieniach.

- **Właściwości:**
  - `from: vector2d`, `to: vector2d`, `steps: int`;
  - postęp to liczba kroków (`counter`, `needed = steps`);
  - `art`, `stageAt` i `parts` jak w `TableProp`;
  - `stepMs` (domyślnie 350).
- **Ruch:** każde zaliczone trafienie przesuwa obiekt o
  `(to - from) / steps` z animacją `OutCubic`. Ciało jest kinematyczne, a
  kolider jedzie razem z grafiką.
- **Szyna:** rysowana pod spodem (dwie cienkie linie od `from` do `to`,
  `Theme.iron`).
- **Na końcu:** `completed()`, a obiekt zostaje na końcu szyny. `kickSpeed`
  odbija piłkę od obiektu jak w `TableProp`.

### `PropHoist` (nowy, `kit/PropHoist.qml`)

Kosz na linie przenosi piłkę.

- **Właściwości:**
  - `anchor: vector2d` (punkt zawieszenia liny, rysowanej od `anchor` do
    kosza);
  - `pick: vector2d` (miejsce, gdzie kosz czeka na piłkę);
  - `path: [vector2d, ..]` (droga kosza od `pick` do zrzutu);
  - `dropVelocity: vector2d`;
  - `travelMs` (domyślnie 1400);
  - `art` (kosz pusty i pełny), `counter`, `needed`, `active`.
- **Przebieg:** piłka wjeżdża do kosza (sensor jak w `PropInlet`), kosz
  jedzie torem z piłką, na końcu ją zrzuca, wraca pusty i liczy +1.
- **Ruch piłki:** można użyć `BallManager.carry(ball, path)`, które już
  istnieje, albo ruchu z `KickoutHole`.
- **Sygnały:** `lifted(int progress)`, `completed()`.

### Testy komponentów

`ElementCheck` dostaje po jednym świecie na komponent:

- `TableProp`: `angle`, `active`, `external`, `toggle`, `present`;
- `PropInlet`: wjazd, zamknięty, schowek 2 i wypuszczenie;
- `PropSlide`: kroki i koniec;
- `PropHoist`: przeniesienie.

## Rysowanie SVG (wszyscy)

- **Pliki:** `src/art/fN_nazwa.svg` (np. `f2_cart.svg`,
  `f2_cart_empty.svg`). CMake zbiera je globem, więc nie trzeba niczego
  dopisywać. Beczka zostaje bez prefiksu.
- **Styl jak w `barrel.svg`:**
  - widok z góry albo z przodu, prosta bryła, 7–15 ścieżek;
  - jasny obrys `#D9C39A` o grubości 1.6;
  - wypełnienia ciepłe i stonowane;
  - akcent w kolorze `lightColor` piętra.
- **Rozmiar:** `viewBox` w proporcji `artWidth:artHeight`.
- **Kolider:** wielokąt wypukły, maks. 8 punktów, nigdy większy niż obrazek.
- **Wielkość obiektów:** co najmniej 2 średnice piłki (48 jednostek) w
  krótszym wymiarze. Wyjątek to obiekty z natury cienkie (dźwignia, szyba),
  ale wtedy co najmniej 30. Właściciel chce łatwo trafiać.
- **Symbole celu (`Objective`/`Insert`):** nigdy na obiekcie, tylko nad nim
  albo pod nim (`uwagi.md` pkt 24).

## Piętra

Kolumna „Typ” odnosi się do tabeli mechanik. Identyfikatory `questId` i
liczniki zostają, chyba że wiersz mówi inaczej. Kroki w `floors.json` są
zmieniane tylko tam, gdzie wiersz to wymienia.

### F1 Parter (opus-tide). Wizytówka: rozbijanie

| Przedmiot | Typ | Szczegóły |
|---|---|---|
| Beczka `f1.barrel` | rozbijanie | gotowa, bez zmian |
| Skrzynia `f1.crate` | licznik | Wg uwagi 1c: trafia się w samą skrzynię, bez pękania i wieka. Jedna grafika `f1_crate`, kolider jak obrazek, `needed 3`, 3 kropki w rzędzie nad skrzynią, `breaks: false`. Znika `StandupTarget`, osobne `ProgressDots` i płytka. Zapałki zostają jako `Insert` nad skrzynią. |
| Lampa `f1.lamp` | wlot | Zamiast `KickoutHole`: `PropInlet` z grafiką `f1_lamp_dark` / `f1_lamp_lit`, ok. 64×80. Otwór u dołu lampy, zatyczka przy braku zapałek (`active: Quest.has("item.matches")`), `holdWhile: Narrator.beatActive`, wyrzut jak dziś. Symbol lampy nad nią (uwaga 1d). |

### F2 Magazyn (sonnet-sedge). Wizytówka: pchanie i wciągarka

Rozwiązuje uwagi 2a, 2b, 2d i 2e.

| Przedmiot | Typ | Szczegóły |
|---|---|---|
| Lampa na haku `f2.lamp` | kołysanie | `TableProp` `f2_lantern_dark` / `f2_lantern_lit`, `swing: 18`, `pivot` u haka, `needed 1`, `breaks: false`, `active` = zapałki (`blocked` → `sayLock`). Zastępuje `Mover`. Symbol nad hakiem. |
| Wózek z naftą `f2.shelf` | pchanie | Zamiast dwóch półek z pudłami i liter N-A/F-T-A: `PropSlide` wózek z bańką (`f2_cart`) na szynie wzdłuż górnej części stołu, 5 kroków, `counter: "f2.kerosene"`, `needed 5`, `active` = `light.2`. Na końcu szyny wózek uderza w ścianę, bańka spada (`f2_cart_empty`, grafika bańki obok) i `item.kerosene` jak dziś. Usunąć półki, `TargetBank` i `shelfProxy`. Teksty `f2.hint.shelf` / `f2.hint.kerosene`: „Pchnij wózek z naftą do końca szyny”. |
| Wciągarka `f2.loop` | przeniesienie | Zamiast spirali z 24 `RopeWall`: `PropHoist`. Kosz czeka przy lewej stronie środka stołu, piłka wjeżdża, lina wciąga ją pod górną krawędź i zrzuca w prawo nad wózek. `counter: "f2.ropes"`, `needed 3`, `active` = `light.2`. Grafika `f2_basket` / `f2_basket_full` oraz krążek u góry. Po 3 kursach `item.rope` jak dziś. Teksty: „Wjedź do kosza wciągarki”. |
| Mysz `f2.mouse` | bez zmian | symbol mysiej nory nad celem (uwaga 2e) |
| Worek mąki | bumper | bez zmian |

### F3 Kuchnia (sonnet-sedge). Wizytówka: piec otwierany i nabijany

| Przedmiot | Typ | Szczegóły |
|---|---|---|
| Kosze z drewnem `f3.pots` ×3 | licznik | 3× `TableProp` `f3_woodbasket` w miejscach garnków, okrągłe ok. 48, wspólny `counter: "f3.firewood"`, `needed 12`, `showLamps: false`, `kickSpeed 500`. Każde trafienie dokłada polano do stosu, który już jest drukiem. Znikają `Bumper` i obrączki z `Rectangle`. Teksty: garnki → kosze z drewnem. |
| Piec `f3.stove` | zamknięte, potem otwarte | `PropInlet` `f3_stove_closed` / `f3_stove_open` / `f3_stove_lit`, ok. 72×80. Drzwiczki są zatyczką do czasu, aż drewno ≥ 12 i są zapałki. Potem drzwiczki otwierają się (stan 1) i wjazd zapala piec (stan 2, `light.3`). Zastępuje `KickoutHole`. |
| Czajnik `f3.kettle` | spinner | bez zmian |
| Kubek `f3.mug` | licznik (1) | `TableProp` `f3_mug_empty` / `f3_mug_full`, `breaks: false`, `active` = `f3.kettle`, `blocked` → podpowiedź. |
| Kot `f3.cat` | rollover | bez zmian |

### F4 Sypialnia (sonnet-sedge). Wizytówka: zdjęcia po kolei

| Przedmiot | Typ | Szczegóły |
|---|---|---|
| Lampka nocna `f4.lamp` | pętla + wskaźnik | Sznurek (`LoopLane`) zostaje. Lampka to `TableProp parts: []`, `external` = `light.4 ? 1 : 0`, grafika `f4_lamp_dark` / `f4_lamp_lit`. |
| Zdjęcia `f4.photo1..4` | licznik (1) w kolejności | 4× `TableProp` `f4_photoN` / `f4_photoN_lit`, ok. 48×40. Aktywne jest tylko następne zdjęcie; trafienie złego → `blocked` → cofnięcie postępu jak dziś. Zastępuje `SequenceTargets`. Kolejność trzyma piętro. |
| Szkatułka `f4.box` | zamknięte, potem otwarte | `PropInlet` `f4_chest_locked` / `f4_chest_open` / `f4_chest_empty`. Bez klucza i światła zamknięta, z kluczem wieko się otwiera, wjazd daje dziennik (`item.logbook`). |
| Łóżko + 2 bumpery | bez zmian | — |

### F5 Pokój radiowy (sonnet-sedge). Wizytówka: telegraf z przełącznikami

| Przedmiot | Typ | Szczegóły |
|---|---|---|
| Lampa biurkowa `f5.lamp` | rampa + wskaźnik | Rampa zostaje. Lampa to `TableProp parts: []`, `external`, `f5_desklamp_dark` / `_lit`. |
| Gałka `f5.knob` | spinner | bez zmian |
| Słuchawki `f5.headphones` | wlot | `PropInlet` `f5_headphones` / `f5_headphones_on`, wlot w muszli, `active` = fala (`f5.wave`). Zastępuje `KickoutHole`. |
| Telegraf `f5.telegraph` | przełącznik ×3 | 3× `TableProp mode: "toggle"` (`f5_key_up` / `f5_key_down`), ok. 40×30, `angle` jak dziś. Trafienie przełącza klawisz. Gdy wszystkie 3 są wciśnięte naraz, depesza zostaje nadana (`f5.telegraph`), a klawisze wracają. Trafienie wciśniętego klawisza go zwalnia, więc trzeba celować w niewciśnięte. Zastępuje sekwencję z resetem. Hint: „Wciśnij wszystkie trzy klawisze naraz”. |
| Kable ×3 | bumpery | bez zmian |

### F6 Warsztat (haiku-wren). Wizytówka: reakcja łańcuchowa

| Przedmiot | Typ | Szczegóły |
|---|---|---|
| Lampa `f6.lamp` | łańcuch | Dziś ukryta reguła „upadek narzędzia zapala lampę” staje się widoczna. Młotek wisi na tablicy nad wyłącznikiem lampy (`TableProp parts: []`, `f6_switch_off` / `_on`, `external`). Zbity młotek spada animacją (ok. 400 ms) na wyłącznik. Wyłącznik się przełącza, a lampa (`TableProp parts: []`, `f6_lamp_dark` / `_lit`, `external`) zapala się, jeśli są zapałki. Bez zapałek wyłącznik pstryka, ale lampa nie świeci, i pada podpowiedź. |
| Narzędzia `f6.hammer/pliers/screwdriver` | przewracanie | 3× `TableProp needed: 1`, `breaks: true`, `f6_tool_X` / `f6_tool_X_down`, `angle` jak tablica. Ostatnie zbite narzędzie spada na oliwiarkę: oliwiarka (`TableProp parts: []`, `f6_oilcan` / `f6_oilcan_tipped`, `external`) się przewraca i daje `item.oilcan`. Zastępuje `DropTarget` i `reset()`. |
| Szpula `f6.spool` | spinner | bez zmian |
| Nożyce `f6.shears` | wlot | `PropInlet` `f6_shears_open` / `f6_shears_cut`, `active` = szpula. Zastępuje `KickoutHole`. |
| Imadło `f6.vise` | licznik (1) | `TableProp` `f6_vise_open` / `f6_vise_wick`, ok. 52×40, `active` = nożyce, `breaks: false`. Znika 10 `Rectangle`. |
| Kowadło | bumper | bez zmian |

### F7 Pokój map (haiku-wren). Wizytówka: schowek i multiball

| Przedmiot | Typ | Szczegóły |
|---|---|---|
| Lampa wisząca | captive ball | bez zmian. Grafika lampy `TableProp parts: []`, `external`, `f7_pendant_dark` / `_lit`. |
| Kompas `f7.compass` | rollovery + magnes | bez zmian |
| Kufer z mapami `f7.page` | schowek | `PropInlet keep: true`, `capacity: 2`, `f7_chest` / `f7_chest_one` / `f7_chest_open`, `active` = `item.logbook`. Pierwsza piłka zostaje w kufrze i przychodzi nowa. Druga piłka otwiera kufer: obie wylatują (multiball na 2 piłki) i kartka jest znaleziona (`f7.page`). Zastępuje `KickoutHole` + `Decal logbook`. Hint: „Schowaj dwie kulki w kufrze”. |
| Globus, zwój | bumpery | bez zmian |

### F8 Pokój zegarowy (sonnet-sedge). Wizytówka: zębatki i ciężarki

| Przedmiot | Typ | Szczegóły |
|---|---|---|
| Lampa `f8.lamp` | licznik (1) | `TableProp` `f8_lamp_dark` / `_lit`, `angle` −0,3, ok. 30×40 (większa niż dzisiejsze 12×24, sprawdzić prześwit między kołami), `active` = zapałki. |
| Lejek z oliwą `f8.oil` | wlot | `PropInlet` `f8_funnel` / `f8_funnel_oiled`, `active` = `item.oilcan`. Zastępuje `KickoutHole` + `Canvas`. |
| Korba `f8.crank` | spinner | bez zmian |
| Dzwon `f8.pendulum` | kołysanie + wskaźnik | `TableProp` `f8_bell`, `swing: 14`, `external` = ciężarki, `showLamps: false`. `addWeight()` zostaje w piętrze. Zastępuje `Bumper` + `Canvas`. |
| Ciężarki | wskaźnik | `TableProp parts: []` z `f8_weights_0` … `f8_weights_4` (5 stanów, `stageAt [2,4,6,8]`), `external` = `f8.weights`. Ciężarek zjeżdża w dół w miarę nabijania. |
| Dźwignia `f8.brake` | przełącznik | `TableProp mode: "toggle"`, `f8_lever_up` / `f8_lever_down`, `angle` 1,1, ok. 40×30, `active` = ciężarki ≥ 10. Pierwsze przełączenie daje `f8.mechanism`. |
| Koła zębate | bez zmian | — |

### F9 Galeria (haiku-wren). Wizytówka: wiatr i mały flipper

| Przedmiot | Typ | Szczegóły |
|---|---|---|
| Karabinek `f9.rope` | wlot | `PropInlet` `f9_anchor` / `f9_anchor_roped`, `active` = `item.rope`. Lina rysowana kodem zostaje. |
| Szyby `f9.pane1..6` | licznik (1) | 6× `TableProp` `f9_pane_salty` / `f9_pane_clean` (wspólne), ok. 40×30, `angle` jak dziś, `breaks: false`, `active` = `f9.rope`. Znika ok. 84 `Rectangle`. |
| Lampa sztormowa `f9.lamp` | licznik (1) + `external` | `TableProp` `f9_lantern_dark` / `f9_lantern_lit`, 6 lampek w rzędzie = czyste szyby (`external` = liczba szyb do pokazania, trafienie liczy piętro), `active` = lina + 6 szyb + zapałki. Zastępuje `StandupTarget` + `Rectangle`. |

### F10 Laterna (opus-tide). Wizytówka: snop światła i finał

| Przedmiot | Typ | Szczegóły |
|---|---|---|
| Zbiornik `f10.tank` | licznik | `TableProp` `f10_tank_0` / `f10_tank_1` / `f10_tank_2` (pusty, pół, pełny), `needed 2`, `breaks: false`, `active` = `item.kerosene`. Krok `f10.kerosene` produkuje się po 2 trafieniach; wymaga zmiany w `floors.json` (`requires` dla lampy: `f10.kerosene>=2`, licznik `f10.kerosene`). |
| Knot `f10.wick` | rollover | bez zmian |
| Wielka lampa `f10.lamp` | wlot | `PropInlet` `f10_lamp_dark` / `f10_lamp_ready` / `f10_lamp_lit`, `holdWhile` jak dziś (ignition), `active` = nafta + knot + zapałki. Stan 1 przy samej gotowości. Powiązania z `Beam`, finałem i multiballem bez zmian. |
| Statek `f10.ship` | widoczny w świetle, ruchomy | `TableProp` `f10_ship` / `f10_ship_hit`, `present` = w snopie. Kolider jedzie z `Mover`: najprościej `TableProp` jako dziecko kinematycznego `Mover`, z `position` z jego pozycji (decyzja tide). `needed 6` jak dziś. |
| Skały ×4 | bez zmian | — |

## Podział pracy

| Agent | Zakres |
|---|---|
| opus-tide | komponenty (`TableProp` + `PropInlet` + `PropSlide` + `PropHoist` + warstwa nad piłkami + `ElementCheck`), F1, F10 |
| sonnet-sedge | F2, F3, F4, F5, F8 |
| haiku-wren | F6, F7, F9 |
| opus-beacon | review całości, budowanie, koordynacja weryfikacji |

## Zasady dla wszystkich agentów

- **Faza 1 (teraz):** tylko kod i SVG.
  - Bez budowania, bez uruchamiania aplikacji i bez commitów.
  - Wolno sprawdzać JSON (`python3 -m json.tool plik`) i własne SVG
    skryptem w `tmp/<agent>/`.
- **Własne pliki:** każdy edytuje tylko swoje piętra
  (`src/qml/floors/FloorNN*.qml`), swoje SVG i wpisy swoich pięter w
  `src/story/floors.json` i `src/story/texts_pl.json`.
  - Wspólne pliki JSON zmienia się tylko narzędziem Edit, małymi kawałkami,
    po świeżym odczycie.
  - `GameBot.qml`, `scripts/journey.py`, `rate_c.py` i testy C++: zmiany
    tylko, jeśli zmienił się `questId` albo licznik, i trzeba je wymienić w
    raporcie.
- **Usuwanie:** usunięte elementy usuwa się razem z ich proxy, zmiennymi i
  rysunkami z `Rectangle`. Brak martwego kodu i brak komentarzy w kodzie.
  Identyfikatory po angielsku, teksty dla gracza po polsku.
- **Raport `done`:**
  - lista plików;
  - przedmioty z typem;
  - zmiany w `floors.json` i tekstach;
  - wątpliwości;
  - miejsca, w których kod zakłada API komponentu inaczej niż w tym pliku.
- **Fazy 2–6:** review (beacon) → poprawki → budowanie (beacon) →
  weryfikacja:
  - `scripts/journey.py`;
  - `LayoutCheck` piętra;
  - `FloorShot` z `colliders=1` i bez;
  - `ElementCheck`;
  - bot.

  Po weryfikacji przychodzą poprawki. Na każdą fazę przyjdzie osobne
  zadanie.
