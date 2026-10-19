# Plan przeróbki pięter 2–10 na `TableProp`

Analiza bez zmian w kodzie (sedge, 2026-10-19). Wzorzec: beczka z parteru
(`Floor01GroundFloor.qml`), zasady: `elementy-interaktywne.md`. Źródła: `Floor02..10*.qml`,
`src/story/floors.json`, `uwagi.md` pkt 24. Rozmiary w jednostkach stołu (kulka Ø 24).

Skróty: **TP** = obiekt `TableProp`; **gate** = trafienie liczy się tylko, gdy misja jest gotowa;
**AS** = grafika wielostanowa bez kolidera (lampa zapalona, skrzynka otwarta); **inlet** = wlot,
do którego kulka wjeżdża (rysowany nad kulką). Brakujące cechy `C1…C8` opisane na końcu.

## Podsumowanie

- Do `TableProp`: **39 obiektów** na piętrach 2–10 (F2 6, F3 5, F4 5, F5 3, F6 5, F7 1, F8 3, F9 8, F10 3),
  w tym 4 lampy z wlotem (parter, F3, F10, lejek F8) i 1 obiekt ruchomy (statek F10).
- Zostają zwykłe (spinner, rollover, pętla, magnet, gear, captive ball, zwykłe bumpery): ok. 25 elementów.
  Pięć dekoracyjnych bumperów/skał można później zamienić na TP „bez misji” dla spójności grafiki.
- Nazwy liczników i `questId` zostają bez zmian, więc `floors.json`, `GameBot`, `rate_c.py`,
  `tst_queststate.cpp` i `CoreCheck` nie wymagają poprawek (czytają tylko `f1.crate`, `f1.barrel`, `f10.ship`).
  Wyjątek: F2 (puszki, pkt F2) i teksty podpowiedzi `f2.hint.shelf` w `texts_pl.json`.
- Najtrudniejsze: **F10** (lampa z wlotem + finał + ruchomy statek), **F8** (lejek-wlot, wspólny licznik
  z korbą, dźwignia pod kątem), **F2** (wisząca lampa, 5 puszek, do przeprojektowania wg właściciela).
  Najłatwiejsze: **F9** (6 szyb), **F6** (narzędzia), **F4** (zdjęcia).

## Lampy: wspólny problem (każde piętro ma krok „lampa”)

Dziś lampa to osiem różnych mechanizmów. Wspólne: wymaga zapałek (`Objective.ready`), po zapaleniu
`Quest.lightFloor(n)`, `LightWave`, 500 pkt. Proponowane rozdzielenie:

| Piętro | Mechanizm dziś | Wariant docelowy |
|---|---|---|
| F1 | `KickoutHole` r22 | **inlet** (wzór: brama zamku) |
| F2 | `Mover` na haku (łuk r44, 30×34) | **hit**: TP wiszący; kołysanie tylko grafiki |
| F3 | piec = `KickoutHole` r22 | **inlet** (drzwiczki pieca) |
| F4 | sznurek `LoopLane` | zostaje (lane), lampa = **AS** |
| F5 | druty `Ramp` | zostaje (rampa), lampa = **AS** |
| F6 | brak obiektu: lampę zapala upadek narzędzia | **brak**: dać AS + decyzja właściciela (patrz F6) |
| F7 | `CaptiveBall` + łańcuszek | zostaje, lampa = **AS** z huśtaniem (jest `lampTug`) |
| F8 | `StandupTarget` 12×24 między kołami | **hit**: TP, kąt −0,3 |
| F9 | `StandupTarget` 30×52 + 6 szyb | **hit**: TP, stan z licznika szyb |
| F10 | `KickoutHole` r22 + finał | **inlet** + `holdWhile` (ignition) |

Wniosek: potrzebny jeden komponent lampy (TP + opcjonalny inlet), nie osiem kopii.

## Parter (dla porządku, bez przeróbki w tym zadaniu)

Po akceptacji beczki: skrzynia `f1.crate` (`StandupTarget` 64×52 w (176,28), `needed` 3 → zapałki).
TP: `crate`, `crate_cracked`, `crate_broken`, `stageAt [1,3]`, `breaks true`, pudło 62×50, 3 kropki (row),
bez `kickSpeed`. Usunąć osobne `ProgressDots` i kafelek obok (uwagi 1c). Lampa z wlotem: cecha C5.

## F2 Magazyn

| Element | Dziś | Werdykt | Propozycja | Braki / uwagi |
|---|---|---|---|---|
| Lampa na haku `f2.lamp` | `Mover` łuk, `Decal` storm_lantern, linijka haka | **TP (hit)** | art `lantern_hook`, `lantern_hook_lit`; koło r15 na (140,158−44), `needed 1`, `breaks false`, gate = zapałki | C2 (gate). Kołysanie tylko grafiki po trafieniu, kolider stały. Symbol lampy nad nią (uwaga 2a) |
| Puszki `f2.shelf` (5) | 2 półki, `TargetBank` 24×22, glify „kerosene”, wspólny `f2.kerosene` | **TP ×5** | art `can`, `can_dented`, `can_empty` (kałuża); koło r11; `needed 1`; `stageAt [1]`; `breaks true`; osobne liczniki `f2.can.0..4`, w `onCompleted` podbić `f2.kerosene` do 5 | C2 (gate: `lit && !hasKerosene`). Kropki zbędne (zostaje `kerosene_gauge`). Deski półek jako druk pod spodem, bez kolidera |
| Pętla liny `f2.loop` | 24 `RopeWall` w pierścieniu, `LoopLane` needed 3 | **zostaje** (lane) | jeden druk `rope_coil.svg` zamiast 24 prostokątów dekoru; 3 kropki przy `spool_core` | Właściciel: niezrozumiała (2d). Bez TP; przeprojektować grafikę i podpis hintu |
| Mysz `f2.mouse` | `Mover` 34×18, 5 pkt | **zostaje** (mover) | `Decal mouse` bez zmian | Symbol mysiej nory nad ruchomym celem (uwaga 2e). Ruchome TP: cecha C4 |
| Worek mąki | `Bumper` r17 + `Decal flour_sack` | zostaje; opcja TP | `flour_sack`, `flour_sack_puff`; koło r15; `kickSpeed 450`; bez misji | Tylko spójność grafiki |

Dane misji: `f2.shelf` (element) → proxy `shelfProxy` zastąpić `simulateHit()` pierwszej wolnej puszki;
`floors.json` bez zmian (`f2.kerosene>=5` zostaje sumą). Uwaga 2b: litery N-A, F-T-A i rysunki na skrzyniach
usunąć; kształt puszki ma sam mówić „nafta”, a upadek puszki (kałuża) pokazuje efekt.

## F3 Kuchnia

| Element | Dziś | Werdykt | Propozycja | Braki / uwagi |
|---|---|---|---|---|
| Garnki `f3.pots` (3) | 3 `Bumper` r17 + obrączki z `Rectangle`, 12 pkt „drewna” | **TP ×3** | art `pot`, `pot_hot` (`stageAt [6]`); koło r16; `counter f3.firewood` wspólny, `needed 12`, `breaks false`, `kickSpeed 500` | C7: brak kropek (`lampCount 0`), stos 12 polan zostaje drukiem. Wspólny licznik już działa |
| Piec `f3.stove` | `KickoutHole` r22, symbol `stove` | **TP z inletem** | art `stove`, `stove_lit`; kolider pieca z szczeliną na drzwiczki, wlot r22 | C5 (nad kulką) + gate C2 (drewno 12 i zapałki). Do czasu C5: zostaje dziura z grafiką pod spodem |
| Kubek `f3.mug` | `StandupTarget` 38×45 + `Insert` mug | **TP** | art `mug_cold`, `mug_full`; kolider 34×42 (wielokąt z uchem pominąć); `needed 1`, `breaks false` | C2 (gate = czajnik zagwizdał) |
| Czajnik `f3.kettle` | `Spinner` 40, 3 obroty | **zostaje** (spinner) | druk `kettle` + `LevelSymbol` | Obrotowy element, nie TP |
| Kot `f3.cat` | `Rollover` r18 | **zostaje** (rollover) | symbol `cat`/`cat_sit` | Nie obiekt z kolizją |

Dane misji: bez zmian. Uwaga: dzisiejsze obrączki wokół bumperów mylą tak jak pierścień wokół beczki; znikają
razem z `Rectangle`, bo garnek ma własną grafikę.

## F4 Sypialnia

| Element | Dziś | Werdykt | Propozycja | Braki / uwagi |
|---|---|---|---|---|
| Lampa nocna `f4.lamp` | sznurek: `LoopLane` + ściany, symbol `bedside_lamp` | **zostaje** (lane) + AS | `bedside_lamp`, `bedside_lamp_lit` jako druk dwustanowy | C6 (AS). Sznurek rysowany w kodzie zostaje |
| Skrzynka `f4.box` | `KickoutHole` r18, symbol lockbox | **TP** | art `chest`, `chest_open`; kolider 40×30; `needed 1`, `breaks false`, gate = klucz i światło | C2. Otwarcie trafieniem zamiast dziury: prościej i czytelniej. Odbiór dziennika w `onCompleted` |
| Zdjęcia `f4.photo1..4` | `SequenceTargets` 46×34, kolejność, błędne → bump | **TP ×4** | art `photo_N`, `photo_N_lit` (kotek, lód, kuter, latarnik); kolider 44×32; `counter f4.photoN`, `needed 1`, `breaks false` | C2 (aktywna tylko następna) + sygnał `blocked` na błąd. Pochylenie −0,05 pominąć |
| Ramka nagrody | `Insert photo_empty` | zostaje AS | druk | — |
| Łóżko + 2 bumpery | `Decal bed`, `Bumper` r17 ×2 | **zostaje** | — | Zwykłe bumpery |

Dane misji: bez zmian (`element f4.photoN` zgodne z `questId`).

## F5 Pokój radiowy

| Element | Dziś | Werdykt | Propozycja | Braki / uwagi |
|---|---|---|---|---|
| Lampa biurkowa | `Ramp` druty, symbol `desk_lamp` | **zostaje** (rampa) + AS | `desk_lamp`, `desk_lamp_lit` | — |
| Gałka `f5.knob` | `Spinner` 34 + rysowana tarcza, wskazówka | **zostaje** (spinner) | druk tarczy zostaje (dynamiczna wskazówka) | — |
| Słuchawki `f5.headphones` | `KickoutHole` r18, zablokowana bez fali | **zostaje** (dziura) | art `headphones` pod dziurą (dziura = nauszniki) | Dziura w stole nie wymaga nadwarstwy. Opcja TP z gate `waveOn` |
| Telegraf `f5.tg1..3` | 3 `StandupTarget` (26×26, 26×26, 40×18), pochylenie −0,15, kolejność, zły → reset | **TP ×3** | art `key_dot`, `key_dot_lit`, `key_dash`, `key_dash_lit`; koła r12, prostokąt 40×18; `needed 1`, `breaks false`, gate `lit` | C1 (kąt), C2 (+`blocked`), C3 (stan z zewnątrz, reset po błędzie) |
| Kable ×3 | `Bumper` r17 iron | **zostaje** | — | Zwykłe bumpery |

Dane misji: `register("f5.telegraph")` + `telegraphProxy` zostaje albo przechodzi na grupę; liczniki
`f5.tg1..3` dziś nie istnieją (stan w zmiennej), TP używa `hits`.

## F6 Warsztat

| Element | Dziś | Werdykt | Propozycja | Braki / uwagi |
|---|---|---|---|---|
| Lampa `f6.lamp` | tylko `Objective`, zapala ją upadek narzędzia | **AS + decyzja** | `lamp`, `lamp_lit` jako druk | Ukryta zasada (`toolFall` woła `f6.lamp`). Zaproponować: lampę zapala trafienie lampy-TP albo zostawić regułę i opisać ją w hincie |
| Szpula `f6.spool` | `Spinner` 44, 3 nawinięcia | **zostaje** (spinner) | nić jako druk dynamiczny | — |
| Nożyce `f6.shears` | `KickoutHole` r18 | **TP** | art `shears_open`, `shears_cut`; koło r16; `needed 1`, `breaks false`, `kickSpeed 350`, gate = szpula | C2 |
| Imadło `f6.vise` | `StandupTarget` 44×30 + imadło z 10 `Rectangle` | **TP** | art `vise_open`, `vise_wick` (knot w szczękach); pudło 44×28; `needed 1`, gate = nożyce, nagroda: knot | C2. Znika blok `Rectangle` |
| Narzędzia `f6.hammer/pliers/screwdriver` | 3 `DropTarget` 30×30 w pochylonej tabliczce | **TP ×3** | art `tool_X`, `tool_X_down` (6 plików) + druk `tool_board`; pudło 30×30; `needed 1`, `breaks true` (spadek = zniknięcie kolidera) | C2 (gate `lit` lub zapałki). Reset (`reset()`) zastąpić gate-em |
| Kowadło | `Bumper` r17 + `Decal anvil` | zostaje; opcja TP | `anvil`, `kickSpeed 350` | — |
| Oliwiarka | `Insert oilcan` | zostaje AS | druk | — |

Dane misji: bez zmian. Po przeróbce znikają `spoolProxy`-podobne proxy dla narzędzi (TP rejestruje się sam).

## F7 Pokój map

| Element | Dziś | Werdykt | Propozycja | Braki / uwagi |
|---|---|---|---|---|
| Lampa wisząca | `CaptiveBall` + łańcuszek, symbol `pendant_lamp` | **zostaje** + AS | `pendant_lamp`, `_lit`; huśtanie już jest | — |
| Kompas `f7.compass.1..4` | 4 `Rollover` r14 na okręgu + `Magnet` + igła | **zostaje** | druk róży wiatrów | Powierzchnie, nie obiekty |
| Strona `f7.page` | `KickoutHole` r18 + `Decal logbook` | **TP** | art `atlas`, `atlas_open` (wyrwana strona); pudło 40×30; `needed 1`, gate = dziennik | C2. Wariant: zostaje dziura |
| Globus, zwój | 2 `Bumper` r17 + `Decal` | zostają; opcja TP | `globe`, `map_scroll`, `kickSpeed 450` | — |

Dane misji: bez zmian. Najmniej pracy ze wszystkich pięter.

## F8 Pokój zegarowy

| Element | Dziś | Werdykt | Propozycja | Braki / uwagi |
|---|---|---|---|---|
| Lampa `f8.lamp` | `StandupTarget` 12×24, kąt −0,3, między 2 kołami | **TP (hit)** | art `clock_lamp`, `clock_lamp_lit`; pudło 12×24 obrócone; `needed 1`, gate = zapałki | C1 (kąt). Koła `Gear` zostają |
| Lejek `f8.oil` | `KickoutHole` r18 + `Canvas` lejek 58×44 | **inlet** | art `oil_funnel`, `oil_funnel_poured` | C5: dziura w obiekcie, wlot nad kulką; do tego czasu dziura + grafika pod spodem |
| Korba `f8.crank` | `Spinner` 34 + bęben, linka, ciężarek | **zostaje** (spinner) | dynamiczny wał zostaje | Wspólny licznik z dzwonem |
| Dzwon (`f8.pendulum`) | `Bumper` r12 + `Canvas` dzwon, wahadło `CaptiveBall` | **TP** | art `bell`, `bell_ring`; koło r12; `counter f8.weights`, `needed 10`, `breaks false`, `kickSpeed 400` | C3 (licznik prowadzi piętro: `addWeight` + `Narrator.meter`), C7 (bez kropek). Wahadło zostaje |
| Dźwignia `f8.brake` | `StandupTarget` 40×7, kąt 1,1 | **TP** | art `lever`, `lever_down`; cienkie pudło 40×7 obrócone; gate = 10 ciężarków | C1 (kąt), C2 |
| Koła zębate ×2 | `Gear` | **zostaje** | — | Obracają się, nie TP |

Dane misji: `f8.weights` liczone w dwóch miejscach (korba i dzwon): zostawić `addWeight()` w piętrze,
TP tylko zgłasza `struck`.

## F9 Galeria

| Element | Dziś | Werdykt | Propozycja | Braki / uwagi |
|---|---|---|---|---|
| Karabinek `f9.rope` | `KickoutHole` r18, symbol `carabiner` + rysowana lina | **TP** | art `anchor`, `anchor_roped`; koło r16; `needed 1`, gate = lina w plecaku | C2. Lina (22 `Rectangle`, kołysze się od wiatru) zostaje kodem |
| Szyby `f9.pane1..6` | 6 `StandupTarget` 34×26, kąty 0,2–0,45, + ~14 `Rectangle` na szybę | **TP ×6** | art `pane_salty`, `pane_clean` (wspólne); pudło 34×26 obrócone; `counter f9.paneN`, `needed 1`, `breaks false`, gate = lina | C1 (kąt), C2. Z ~84 `Rectangle` robi się 6 obrazków |
| Lampa `f9.lamp` | `StandupTarget` 30×52 + latarnia z `Rectangle`, 6 kwadracików szyb | **TP (hit)** | art `lantern_dark`, `lantern_lit`; pudło 30×52; 6 lampek w rzędzie = czyste szyby | C3 (stan z licznika szyb, nie z własnych trafień), C2 (gate: lina, 6 szyb, zapałki) |
| Szyny ×3 | `StandupTarget` 7×20, `rain_iron` | **zostaje** | — | Dekoracja toru liny |

Dane misji: bez zmian. Uwaga: 8 obrazków SVG ładowanych synchronicznie (`asynchronous false`) przy
wejściu na piętro; sprawdzić znacznik `load.9` w `FrameMeter`.

## F10 Latarnia

| Element | Dziś | Werdykt | Propozycja | Braki / uwagi |
|---|---|---|---|---|
| Zbiornik `f10.tank` | `StandupTarget` 40×50 + `Rectangle` obręcze i wskaźnik | **TP** | art `tank_empty`, `tank_full`; wielokąt 40×50 ze ściętymi rogami; `needed 1`, gate = nafta | C2. Wskaźnik poziomu zostaje w grafice stanu |
| Knot `f10.wick` | `Rollover` r16 + rurka | **zostaje** (rollover) | druk | Powierzchnia, nie obiekt |
| Wielka lampa `f10.lamp` | `KickoutHole` r22, nakładki naftowe, `igniting` | **TP z inletem** | art `great_lamp_dark`, `_armed`, `_lit`; kolider wokół wlotu | C1 + `holdWhile`/wyrzut + gate (nafta, knot, zapałki). Zależy od wyniku C1; wiązanie z `Beam`, finałem i multiballem |
| Statek `f10.ship` | `Mover` 34×16, 6 trafień, tylko gdy oświetlony | **TP ruchomy** | art `ship`, `ship_hit`; pudło 34×16 | C4 (kolider na kinematycznym ciele), gate = w wiązce światła. Boje (6) zostają jako druk |
| Skały ×4 | statyczne koła r9 + `Rectangle` | **zostają** | opcja `rock` | `CoreCheck` używa skały |
| Bumper (52,180) | `Bumper` r16 | **zostaje** | — | — |

Dane misji: bez zmian (`f10.ship>=6`). `shipProxy.simulateHit()` zastąpić TP lub zostawić.

## Cechy brakujące w `TableProp`

1. **C1 `angle`**: obrót grafiki i `parts` (szyby, dźwignia, lampa F8, telegraf). Dziś trzeba ręcznie obracać punkty.
2. **C2 `active` + `blocked(at)`**: gate; przy `active false` trafienie nie liczy się, gra `knockSound`,
   piętro dostaje sygnał (hint „najpierw…”). Używają: puszki, zdjęcia, telegraf, kubek, skrzynka, szyby, lampy F8 i F9, imadło i inne.
3. **C3 postęp z zewnątrz**: `progress` brany z bindingu (szyby → lampa F9, `telegraphStep`, ciężarki), z wyłączonym
   `Quest.add`. Dziś `counter` zawsze dolicza sam.
4. **C4 obiekt ruchomy**: kolider na kinematycznym ciele (statek, opcjonalnie lampa na haku), grafika podąża.
5. **C5 inlet i warstwa nad kulką**: wlot, zatrzymanie kulki, animacja, wyrzut (`ejectVelocity`, `holdWhile`),
   osobna warstwa rysowania w `FloorStage` (już w TODO w `elementy-interaktywne.md`). Dotyczy: parter, piec F3, lejek F8, wielka lampa F10.
6. **C6 `AS`**: grafika wielostanowa bez kolidera (lampy F4, F5, F6, F7; ramka F4; oliwiarka F6). Można jako TP z `parts: []`,
   ale czystsze osobny lekki komponent, który bierze stan z flagi `Quest`.
7. **C7 `lampCount`**: 0 wyłącza kropki (garnki, dzwon, dźwignia), bo dziś `needed > 1` zawsze rysuje kropki.
   Przy 6 lampkach (lampa F9) układ rzędu wystarczy.
8. **C8 grupa kolejności**: wspólna logika „następny aktywny, zły → reset” (zdjęcia F4, telegraf F5), dziś w
   `SequenceTargets`. Wystarczy `active` + `blocked`, grupa może zostać w piętrze.

Kwestie poboczne: `minHitSpeed 60` i `cooldownMs 150` odrzucają wolne dotknięcia (dla garnków i dzwonu
sprawdzić w `ElementCheck`); `Quest.has()` na liczniku z `needed 1` (zdjęcia, szyby, `f6.hammer`) sprawdzić w teście;
kolejność symboli: nigdy nie na obiekcie, tylko nad lub pod (uwagi pkt 24, wszystkie piętra).

## Proponowana kolejność

1. **F9** (6 szyb z C1–C2, potem lampa przy C3) – najwięcej prostych TP, dużo oszczędzonych `Rectangle`.
2. **F6** (narzędzia, imadło, nożyce) – C1–C2.
3. **F4** (zdjęcia, skrzynka) – C2, wzorzec kolejności (C8).
4. **F3** (garnki, kubek) – C7; piec dopiero po inlecie.
5. **F7** (strona) – jeden obiekt, szybko.
6. **F5** (telegraf) – C1–C3.
7. **F2** (puszki + przeprojektowanie półek, lampa na haku) – wymaga decyzji projektowej (uwagi 2a, 2b, 2d).
8. **Inlet** (C5) razem z parterem: lampa F1, potem piec F3, lejek F8.
9. **F8** (dzwon, dźwignia, lampa) i na końcu **F10** (wielka lampa, zbiornik, statek ruchomy).

Po każdym piętrze: `scripts/journey.py`, `LayoutCheck`, zrzut z `colliders=1`, w logu `FrameMeter` znaczniki
`load.N` i `unload.N` (chodzi o hitch przy ładowaniu obrazków).
