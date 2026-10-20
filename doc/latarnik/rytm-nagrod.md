# Rytm nagród: piętra 1–10

Audyt: ile sekund mija między kolejnymi informacjami zwrotnymi dla gracza, gdzie są cisze dłuższe niż ~45 s i które kroki nie mają wyraźnego sygnału. Tylko odczyt; w `src` nic nie zmieniono.

## Skąd liczby

- **Stan drzewa:** HEAD (po 011db1a) plus niezatwierdzone prace tide'a: `kit/ArrivalWire.qml` (nowy), `kit/EntryLane.qml` (ładuje `ArrivalWire`), `GameBot.qml`, `CMakeLists.txt`. Zasięgi „zapalone" (`t1lit`) i „wejście na schody" (`t1stairs`) zmierzono właśnie na tym drzewie. Wcześniejszy pomiar (przed edycjami tide'a) był inny; różnice niżej.
- **Zasięg:** ShotTest (`doc/latarnik/playtest.md`), kolumna best-of left/right/small, stan `lit`. Dla zasięgu „wejście na schody" stan `lit` ze schodami otwartymi (`bash tmp/sedge/shottest_all.sh t1stairs lit 1`).
- **Model czasu:** `sekundy = strzały × 4,5 s / zasięg`. Jedno dotknięcie daje 3 trafienia w klastrach bumperów/spinnerów (F3 garnki, F5 gałka, F8 korba), w pozostałych miejscach 1. Dla kompasu F7 użyto `p/4` (4 trafienia w kolejności).
- **Kalibracja ×0,45:** bot na piętrze 1 (przed edycjami tide'a) otwierał schody w medianie 39 s (23–58) przy modelu 101 s; najdłuższa przerwa bez nagrody mediana 42 s, max 125 s; około 5,4 nagrody na minutę. Kalibracja jest sprawdzona tylko na F1. Kolumna „cal" to model × 0,45 i jest orientacyjna; model to górne ograniczenie dla początkującego gracza.
- **Wspinaczka** = czas od otwarcia schodów do wejścia na następne piętro (strzał w wejście schodów z piętra niżej). Zasięg z wiersza `stairs entry` w ShotTest. F3 zostaje na ~10,8% z ShotMap (wiersz ShotTest dla F3 jest znanym artefaktem, nie zmieniano).

## Mechanizmy sygnału (wspólne)

| zdarzenie | dźwięk | DMD | inne |
|---|---|---|---|
| krok celu zaliczony (`goalStep`) | `reward` | „JACKPOT +N" (2500 × piętro × mnożnik) | haptyka `item_get`, Narrator, ładunek kickbacku |
| zapalenie lampy | `chime_chord` (+`match_strike`, `light_on` na F2, F4, F6–F8) | tekst `fN.lamp.lit` | haptyka `light_on`, `LightWave` zapala pozostałe symbole piętra |
| otwarcie schodów (`celebrateStairs`) | `stairs_open` | scena `celebrate.stairs` | haptyka |
| ukończenie piętra (`celebrateFloor`, warunek `done`) | `level_up` + `chime_chord` | scena `floor_lit` + tytuł piętra | premia podłogi × indeks |
| przedmiot | `item_get` | ikona na DMD (`dmdicons.js`) | haptyka `item_get` |

Uwaga: `celebrateFloor` odpala się przy **`done`**, które obejmuje kroki opcjonalne (klucz F1, lina F2, oilcan F6, itd.), a nie przy otwarciu schodów. Otwarcie schodów ma własny, krótszy sygnał.

## Piętra

Kolumny: **s (model)** to model bez kalibracji, **s (cal)** to ×0,45. „Cisza" to najdłuższy odcinek tego kroku bez żadnego sygnału (dla kroków wielotrafieniowych: czas między trafieniami).

### F1 Parter

Kolejność do schodów: skrzynia (3 trafienia) → zapałki → lampa. Opcjonalnie: beczki B/E/C/A/K/Z → klucz.

| krok | zasięg % | s (model) | s (cal) | sygnał końca kroku |
|---|---|---|---|---|
| skrzynia ×3 | 14,9 (lewa tylko 3,6) | 91 | 41 | `wood_creak` + punkty po trafieniach 1–2, na 3.: `item_get`, haptyka, ikona zapałek, „f1.matches.taken" |
| lampa | 24,6 | 18 | 8 | `chime_chord`, haptyka `light_on`, „f1.lamp.lit", fala światła |
| wspinaczka | 2,1 | 214 | 96 | `stairs_open`, scena schodów (otwarcie), potem nic aż do wejścia; na przeszkodzie dolna orbita daje `chime_up` i „f1.orbit.closed" gdy schody zamknięte |
| (opc.) beczki ×6 | 8–17 | ~190 | ~85 | `wood_knock`, 50 pkt, „f1.barrel.broke"; ramię (3 beczki) `chime_chord` + „f1.arm.done"; klucz `chime_chord` + „f1.key.drop" |
| (opc.) klucz | 12–19 | 20 | 9 | `item_get`, 500 pkt, „f1.key.found" |

Najdłuższa cisza: wspinaczka (96 s cal, 214 model). Skrzynia: pierwsze trafienie ma `wood_creak` i punkty, więc nie jest to cisza.

### F2 Spiżarnia

Do schodów: lampa (potrzebne zapałki z F1) → półka (≥5 trafień) → nafta. Opcjonalnie: pętla (≥3 przejścia) → lina.

| krok | zasięg % | s (model) | s (cal) | sygnał końca |
|---|---|---|---|---|
| lampa | 19,5 | 23 | 10 | `match_strike`, `flame_whoosh`, `chime_chord`, `light_on`, haptyka, „f2.lamp.lit" |
| półka ×5 | 8,7 | 259 | 116 | `chime_1` przy każdej literze + „f2.letters.N"; na końcu `item_get`, haptyka, „f2.kerosene", ikona nafty |
| wspinaczka | 2,6 | 173 | 78 | jw. |
| (opc.) pętla ×3 | 7,2 | ~190 | ~85 | `item_get`, haptyka, „f2.rope.done", ikona liny |

Półka jest najwolniejszym krokiem do schodów, ale ma sygnał na każdą literę, więc cisza między sygnałami to ~23 s (cal). Krok zasługuje na uwagę tylko jako **ogólna długość** (116 s cal).

### F3 Kuchnia

Do schodów: garnki (12 trafień) → drewno → piec (kickout, potrzebuje drewna i zapałek) → kubek.

| krok | zasięg % | s (model) | s (cal) | sygnał końca |
|---|---|---|---|---|
| garnki ×12 | 27,2 (klaster ×3) | 66 | 30 | licznik „DREWNO n/12" w Narratorze; przy 12.: `chime_chord`, haptyka, 200 pkt, „f3.wood.full" |
| piec | 22,6 | 20 | 9 | `chime_chord`, haptyka `light_on`, 500 pkt, fala, „f3.stove.lit" |
| kubek | 11,8 | 38 | 17 | `wood_knock` i 150 pkt z celu, świeci się, tekst „f3.mug" + ikona; **brak `chime_chord`/`item_get` i haptyki — najsłabszy sygnał kroku wymaganego do schodów** |
| wspinaczka | ~10,8 (ShotMap) | 42 | 19 | jw. |
| (opc.) czajnik, kot | — | — | — | czajnik: `kettle_whistle`, 200 pkt, haptyka; kot: `chime_up`, 150 pkt, haptyka `hit` |

Kubek to krok wymagany do schodów bez wyraźnej informacji zwrotnej.

### F4 Sypialnia

Do schodów: lampa → skrzynka pod łóżkiem (potrzebny klucz z F1 i światło) → dziennik. Opcjonalnie: 4 zdjęcia.

| krok | zasięg % | s (model) | s (cal) | sygnał końca |
|---|---|---|---|---|
| lampa | 19,0 | 24 | 11 | `match_strike`, `chime_chord`, `light_on`, haptyka, „f4.lamp.lit" |
| skrzynka | 13,3 | 34 | 15 | `item_get`, haptyka, „f4.box.open", ikona dziennika |
| wspinaczka | 1,0 | **450** | **202** | jw. |
| (opc.) zdjęcia ×4 | — | — | — | `bell_small`, haptyka `hit`; po czterech `chime_chord` + „f4.photos.all" |

Wspinaczka jest wyraźnie najdłuższym odcinkiem całej gry w tym pomiarze.

### F5 Radiostacja

Do schodów: lampa → gałka (strojenie, fala 20 s) → słuchawki (potrzebna fala). Opcjonalnie: telegraf.

| krok | zasięg % | s (model) | s (cal) | sygnał końca |
|---|---|---|---|---|
| lampa | 20,5 | 22 | 10 | `match_strike`, `chime_chord`, haptyka, „f5.lamp.lit" |
| gałka | 11,8 (klaster ×3) | 76 | 34 | miernik „STROJENIE" w Narratorze na bieżąco; fala złapana: `chime_chord`, haptyka, „f5.wave.caught"; zgubiona: `wood_creak` + „f5.wave.lost" |
| słuchawki | 26,7 | 17 | 8 | `chime_chord`, haptyka, „f5.headphones" |
| wspinaczka | 1,0 | **450** | **202** | jw. |

Fala trwa 20 s (`waveTimer`) a zasięg słuchawek ~27%, więc ok. 30% prób zgubi falę przed słuchawkami.

### F6 Warsztat

Do schodów: lampa → szpula (3 przejścia) → nożyce → imadło → knot. Opcjonalnie: młotek/obcęgi/śrubokręt → oilcan (potrzebny na F8).

| krok | zasięg % | s (model) | s (cal) | sygnał końca |
|---|---|---|---|---|
| lampa | 19,0 | 24 | 11 | `match_strike`, `chime_chord`, `light_on`, haptyka, „f6.lamp.lit" |
| szpula ×3 | 6,2 | 218 | 98 | po każdym przejściu 10 pkt, kropka licznika i tekst „f6.spool.N"; na końcu 200 pkt + „f6.spool.done" (**bez dźwięku i haptyki**) |
| nożyce | 14,9 | 30 | 14 | `rope_creak`, haptyka `hit`, 50 pkt, „f6.shears.done" |
| imadło/knot | 17,9 | 25 | 11 | `item_get`, haptyka, 500 pkt, „f6.vise.wick", ikona knota |
| wspinaczka | 2,1 | 214 | 96 | jw. |
| (opc.) narzędzia ×3 | 12–19 | ~100 | ~45 | `metal_ding`, haptyka, 20 pkt; po trzecim `item_get` + ikona oilcana |

Szpula to krok o najniższym zasięgu (6,2%) bez dźwięku końca.

### F7 Mapy

Do schodów: lampa → kompas (4 ścieżki w kolejności) → strona (potrzebny dziennik z F4).

| krok | zasięg % | s (model) | s (cal) | sygnał końca |
|---|---|---|---|---|
| lampa | 14,4 | 31 | 14 | `match_strike`, `chime_chord`, haptyka, „f7.lamp.lit" |
| kompas ×4 | 10,1 na ścieżkę (p/4, orientacyjnie) | 178 | 80 | po trafieniu `chime_up` + 20 pkt + tekst kroku; zła ścieżka tylko `bump` i haptyka; na końcu `chime_chord`, haptyka, „f7.compass.done" |
| strona | 20,5 | 22 | 10 | `page_turn`, `chime_chord`, haptyka, 300 pkt, „f7.page" |
| wspinaczka | 0,5 | **900** | **405** | jw. |

Brak kroków opcjonalnych, które wypełniłyby wspinaczkę.

### F8 Zegar

Do schodów: lampa → olej (potrzebny oilcan z F6) → korba (≥10 ciężarków) → wskazówki.

| krok | zasięg % | s (model) | s (cal) | sygnał końca |
|---|---|---|---|---|
| lampa | 21,5 | 21 | 9 | `match_strike`, `chime_chord`, `light_on`, haptyka, „f8.lamp.lit" |
| olej | 19,0 | 24 | 11 | `chime_chord`, haptyka, 200 pkt, „f8.oil.done"; bez oilcana `gear_grind` |
| korba ×10 | 14,9 (klaster ×3) | 91 | 41 | `hit` + haptyka; po 10: `chime_chord`, haptyka, 200 pkt, „f8.weights.full" |
| wskazówki (3 płytki po kolei, zamiast hamulca) | do zmierzenia | – | – | `gear_tick` + 50 pkt za płytkę; po trzeciej `chime_chord`, haptyka `light_on`, 300 pkt, „f8.mechanism" |
| wspinaczka | 0,0 (0 z 390 strzałów) | brak | brak | jw. |

### F9 Galeria

Do schodów: lina (potrzebna lina z F2) → lampa → szyby 1–6.

| krok | zasięg % | s (model) | s (cal) | sygnał końca |
|---|---|---|---|---|
| lina | 28,8 (lewa 23,1) | 16 | 7 | `rope_creak`, haptyka, 200 pkt, „f9.roped" |
| lampa | 27,7 | 16 | 7 | `match_strike`, `chime_chord`, haptyka, „f9.lamp.lit" |
| szyba 1 | 15,7 | 29 | 13 | `glass_wipe`, haptyka `hit`, 20 pkt, „f9.pane.N" |
| szyba 2 | 8,7 | 52 | 23 | jw. |
| szyba 3 | 11,8 | 38 | 17 | jw. |
| szyby 4–6 | 60,8 / 39,2 / 28,8 (tylko mała łapka) | 7 / 12 / 16 | 3 / 5 / 7 | jw.; po szóstej `chime_chord`, haptyka, 300 pkt, „f9.panes" |
| wspinaczka | 3,1 (ok) | 145 | 65 | jw. |

Szyby 1–3 są wolne (8–16%), szyby 4–6 szybkie i dostępne tylko małą łapką.

### F10 Latarnia

Do schodów: brak (finał). Ukończenie: zbiornik (potrzebna nafta z F2) → knot (potrzebny knot z F6) → lampa → statek (6 trafień).

| krok | zasięg % | s (model) | s (cal) | sygnał końca |
|---|---|---|---|---|
| zbiornik | 23,1 | 20 | 9 | `chime`, haptyka, 200 pkt, „f10.kerosene"; bez nafty `hit` |
| knot | 15,9 | 28 | 13 | `chime_up`, haptyka, 200 pkt, „f10.wick" |
| lampa | 43,8 (mała łapka) | 10 | 5 | `match_strike`, `chime_chord`, haptyka, 1000 pkt, „f10.lamp.lit", multiball |
| statek ×6 | 47,1 (mała łapka) | 57 | 26 | `chime_up`, `200 × trafienia` pkt, „f10.ship.N"; 6.: 5000 pkt |

## Najdłuższe ciche odcinki (cal / model, s)

| piętro | odcinek | cal | model |
|---|---|---|---|
| F7 | wspinaczka | 405 | 900 |
| F4 | wspinaczka | 202 | 450 |
| F5 | wspinaczka | 202 | 450 |
| F1 | wspinaczka | 96 | 214 |
| F6 | wspinaczka | 96 | 214 |
| F2 | wspinaczka | 78 | 173 |
| F6 | szpula (3 trafienia) | 98 | 218 |
| F2 | półka (5 trafień) | 116 | 259 |
| F7 | kompas | 80 | 178 |
| F9 | wspinaczka | 65 | 145 |
| F8 | wspinaczka | brak wejść (0/390) | — |
| F3 | wspinaczka | 19 | 42 |

Powyżej ~45 s: wszystkie wspinaczki poza F3, szpula F6, półka F2, kompas F7.

## Wyniki do potwierdzenia

Zasięg „wejścia na schody" z `t1stairs` jest wyraźnie niższy niż w pomiarze sprzed edycji tide'a (F1 4,1→2,1, F4 1,5→1,0, F5 2,6→1,0, F7 4,6→0,5, F8 3,1→0; F9 3,9→3,1 jest w normie, F3 to znany artefakt). F8: 0 z 390 strzałów wchodzi na schody, to blokada, nie wolna wspinaczka. Zmieniło się tylko `ArrivalWire`, więc to **pierwszy kandydat na przyczynę** (drut może blokować tor do wejścia). Przed wnioskami o wspinaczce warto sprawdzić botem lub `ShotMap` na stanie bez `ArrivalWire`. Moje liczby wspinaczki traktuj jako **górną granicę** do czasu takiej weryfikacji.

## Propozycje

Wszystkie bez zapisów i bez „podawania" zasięgu.

1. **Wspinaczka (F1, F2, F4–F8)** — najpierw sprawdzić efekt `ArrivalWire` (patrz wyżej). Jeśli to nie on: dodać na każdym piętrze jedno światło prowadzące do wejścia (`ShotArrow` pokazuje tylko cele, wejście schodów nie ma wskazówki) i krok opcjonalny, który wypełni czekanie (jest tylko na F1–F6 i F10).
2. **F3 kubek** — w `mugHit` dodać `sound("chime_chord")` i `haptic("item_get")` (jak w pozostałych krokach wymaganych). Mały koszt, krok wymagany do schodów.
3. **F6 szpula** — 6,2% × 3 przejścia = ~33 s (cal) między sygnałami. Dodać `chime_chord` i haptykę na `onCompleted` (dziś tylko 200 pkt i tekst) oraz dźwięk `metal_ding`/`tick` przy każdym przejściu. Opcjonalnie przesunąć narzędzia (dają `metal_ding` co trafienie) przed szpulę w kolejności celów. Rozszerzenie pierścienia już próbowano i było gorzej (cofnięte).
4. **F2 półka** — 116 s cal, ale z dźwiękiem na każdą literę; wystarczy dodać licznik w Narratorze (jak „DREWNO" na F3).
5. **F5 fala** — wydłużyć `waveTimer` z 20 do 30 s; przy zasięgu słuchawek 27% ~30% fal ginie przed trafieniem.
6. **F7 kompas** — nie ma pomiaru zasięgu na ścieżkę; dodać wiersze `f7.compass.1..4` do ShotTest, a zła ścieżka niech daje wyraźny sygnał „zła kolejność" (dziś tylko `bump`).
7. **F9 szyby 1–3** — wolne (8–16%), podczas gdy 4–6 szybkie i dostępne tylko małą łapką. Poprawić geometrię dojścia do szyby 2 (8,7%) i 3 (11,8%) lewą/prawą łapką, żeby szyby wymagały mniej więcej równego wysiłku.
8. **Bramki między piętrami** — klucz F1 → skrzynka F4, lina F2 (najwolniejszy krok opcjonalny, ~165 s model) → F9, oilcan F6 → olej F8, dziennik F4 → strona F7, nafta F2 i knot F6 → F10. Żaden z nich nie jest w warunku schodów piętra, które je daje, więc gracz może minąć piętro i dowiedzieć się o braku dopiero wyżej. Dodać `item.rope` do warunków schodów F2 i `item.key` do F1, albo wyraźną podpowiedź przy schodach („Zabierz klucz").
9. **`celebrateFloor` na `done`** — z opcjonalnymi krokami piętro „zapala się" dopiero po długim kroku (klucz, lina, oilcan). Rozważyć osobny sygnał dla samego otwarcia schodów (jest `stairs_open`) i oddzielną, większą celebrację dopiero przy `done`.
