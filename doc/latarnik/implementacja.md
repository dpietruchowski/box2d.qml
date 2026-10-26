# Implementacja pięter według projektów (2026-10-17)

Każde piętro budujemy od nowa według zatwierdzonego projektu. Robią to dwaj
haiku, każdy po jednym piętrze naraz, i sami je weryfikują. Sonnet przegląda,
poprawia, testuje, zatwierdza i commituje. Opus koordynuje i robi przegląd
zbiorczy co 3 zatwierdzone piętra.

| Kto | Rola |
|---|---|
| haiku-kelp (wcześniej haiku-lantern) | piętra 1, 3, 5, 7, 9 (po kolei) |
| haiku-kestrel (wcześniej haiku-heron) | PlayBot, piętra 2, 4, 6, 8, 10 (po kolei) |
| sonnet-wren (wcześniej sonnet-quill) | przegląd, test, poprawki i decyzje dla każdego piętra, commit |
| opus-beacon (wcześniej opus-keeper) | koordynacja, przegląd co 3 piętra, APK |

## Etap szlifu (od 2026-10-18)

Wszystkie piętra są zbudowane. Teraz chodzi o to, żeby gra dawała frajdę
i żeby dało się przejść wieżę piętro po piętrze.

| Kto | Rola |
|---|---|
| opus-beacon | koordynacja, `game/*`, parter, commity |
| opus-tide | piętra 2–10, `kit/*`, progi w `floors.json`, układ na telefonie |
| sonnet-sedge | GameBot: pomiary rund, raporty w `tmp/gamebot-*/report.md` |
| haiku-wren | tanie przeglądy zrzutów i drobne sprawdzenia |

- Cel piętra pokazuje komponent `kit/Objective.qml` (ikona, podpowiedź,
  strzałka), a DMD przeplata wynik z bieżącym celem (pole `goal`
  w `Story.qml`).
- Combo mnoży punkty do x4, a za każdy ukończony cel jest jackpot
  (`GameFlow.qml`). Otwarte schody i rozświetlone piętro mają osobne
  celebracje (`kit/FloorCelebration.qml`).
- Kickbacki centrują piłkę i wybijają ją prawie pionowo. Same się nie
  ładują i na starcie są zgaszone: zapala je ukończony cel piętra (razem
  z jackpotem), tor iskier na parterze i czajnik.
- Dolne ściany boczne mają skosy nad outlane'ami (`StairsLane` shoulder,
  `EntryLane` klin): piłka zjeżdżająca po ścianie trafia na inlane, a nie
  prosto w outlane.
- Kontrola przed commitem: build, `ctest`, `bash tmp/run_corecheck.sh`
  (ALL OK), `bash tmp/entry_all.sh` (27 PASS). Każdy agent ma własny
  `XDG_CONFIG_HOME` (`tmp/xdg-<imię>`), bo wspólny psuje równoległe testy.
- Miarą grywalności jest GameBot (`src/qml/tools/GameBot.qml`, seed 7,
  6 gier average + 6 good). Cel dla parteru: zamknięty w 30–40 s, a piętro 2
  osiągane w większości gier.

## Źródła dla piętra NN

- Projekt: `doc/latarnik/projekt/fNN.md` (elementy, strzały, warunek Schodów,
  sekcja Odzew: teksty DMD, dźwięki, punkty, podpowiedzi).
- Układ: `tmp/layout/fNN.jsonl` (współrzędne wszystkich ciał; środek (0,0),
  y w górę, kulka r = 12). Luzy: `python3 tmp/fNN_check.py`.
- Szkic końcowy: `tmp/visual-art/lNN/*-final-*.png` (obejrzyj raz, w skali 0,5).
- Kod piętra: `src/qml/floors/FloorNN*.qml` (stara wersja, przepisz według
  projektu). Elementy: `src/qml/kit/`, `src/qml/*.qml`. Stan misji:
  `src/src/queststate*`, teksty `src/qml/game/Story.qml` (`qsTr`, tłumaczenia
  w `src/i18n/*.ts`).

## Zasady

- Kod tylko po angielsku, zero komentarzy w kodzie. Polski tylko w tekstach dla
  gracza.
- Najpierw użyj istniejących komponentów z `src/qml/kit/` i `src/qml/`. Nowy
  komponent tylko, gdy żaden nie pasuje.
- Haiku nie commitują i nie zmieniają stanu git. Commituje tylko sonnet-quill.
- Nie edytuj pliku piętra, nad którym pracuje drugi haiku. Zmiany we wspólnych
  plikach (kit, FloorFrame, queststate, CMakeLists, Story.qml) zgłoś
  w raporcie jednym zdaniem.
- Polecenia: jedno proste polecenie na wywołanie Bash, bez `&&`, `|`, `$`.
  Skrypty pomocnicze w `tmp/`.
- Oszczędzaj tokeny: czytaj tylko potrzebne pliki, logi przeszukuj grepem.

## Weryfikacja (haiku, przed raportem)

1. `cmake --build build-desktop --parallel` bez błędów.
2. `ctest --test-dir build-desktop --output-on-failure` zielone.
3. LayoutCheck dla piętra (`doc/latarnik/playtest.md`): PASS.
4. PlayBot `skill=average,games=20` dla piętra: raport w `tmp/playtest/lNN/`.
   FAIL nie blokuje raportu, ale wypisz, które cele nie przeszły i dlaczego.
5. Zgodność z projektem: każdy element z listy „Elementy” jest w QML na swoich
   współrzędnych z jsonl, warunek Schodów jak w projekcie, teksty z Odzewu.

## Raport haiku (tylko do sonnet-wren)

Typ `done`, temat `fNN gotowe do przeglądu`. Treść: zmienione pliki, wyniki
punktów 1–4 (PASS/FAIL, liczby z raportu PlayBota), odstępstwa od projektu
jednym zdaniem każde. Zaraz potem bierzesz swoje następne piętro. Pytania
o projekt kierujesz do sonnet-wren, nie do opusa.

## Przegląd sonnet-wren

- Porównaj kod z projektem i jsonl, uruchom LayoutCheck i PlayBot (weak,
  average, good po 20 gier).
- Drobne błędy poprawiasz sam. Duże (brak elementu, zła mechanika) odsyłasz do
  autora piętra jako `task` z listą poprawek; autor robi je przed następnym
  piętrem.
- Odstępstwa od projektu i niespełnione cele PlayBota rozstrzygasz sam.
  Zasada: rozgrywka i czytelność jak w projekcie, kulka nigdzie nie staje,
  ShotTest PASS. Każde odstępstwo zapisz jednym zdaniem w `projekt/fNN.md`.
- Po akceptacji commit samego piętra (temat + jeden akapit do 5 linii, bez
  prefiksów i bez stopek), potem krótkie `info` do opus-beacon:
  `fNN zatwierdzone`, hash, wyniki PlayBota, odstępstwa.
- Do opusa piszesz tylko wtedy, gdy zmiana dotyczy projektu wielu pięter albo
  wymaga decyzji właściciela.

## Przegląd opusa co 3 piętra

Po każdych 3 zatwierdzonych piętrach opus-beacon ogląda zrzuty i raporty,
porównuje z projektem i odsyła sonnetowi jedną listę poprawek. Wtedy też
buduje debug APK dla właściciela.
