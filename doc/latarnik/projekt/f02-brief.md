# Piętro 2 — Magazyn (brief dla projektanta)

Źródło: `doc/latarnik/gra.md`, sekcja „2. Magazyn” i przedmioty. Brief nie zmienia
gra.md. Projekt piętra powstaje w `doc/latarnik/projekt/f02.md`.

**Wstęp (DMD):** „Skrzynie, liny i zapasy. Nafta stoi na dole, z dala od ognia.”

## Strony stołu

- **Wejście** (pas z dołu): lewa strona.
- **Schody** (wjazd w górę): prawa strona, w górnym narożniku, z przerwą na łuku.
- **Właz** (spadek z góry, z piętra wyżej): u góry pośrodku.
- Flippery i proca na dole. Kickback (koło ratunkowe) w lewym outlane, jak na
  każdym piętrze.
- Trzy szewrony (wkładki) przed wjazdem na Schody: zgaszone, gdy Schody są
  zamknięte; po `light.2` `ChaseLights` biegnie w stronę wjazdu.

## Elementy

| Element | Typ (komponent) | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Lampa na haku | tabliczka (`StandupTarget`) | lampa na haku | z zapałkami zapala światło | `light.2` |
| Półki | 3 tory u góry (`Rollover`), litery N-A-F-T-A w torach | półka z literami | każdy przelot zapala następną literę; całe słowo daje naftę | `f2.kerosene` (0..5), `item.kerosene` |
| Liny | pętla (`LoopLane`), 3 przejazdy w oknie 6 s | zwój liny | daje linę | `f2.ropes` (licznik), `item.rope` |
| Worki z mąką | 2 miękkie odbijacze (`Bumper`), biały rozbłysk | worek | klimat | — |
| Mysz | ruchoma tabliczka na półce (`Mover`), „Pisk!” | mysia dziurka | smaczek | — |

## Przedmioty

| Przedmiot | id | Skąd | Do czego | Na miejscu |
|---|---|---|---|---|
| Zapałki | `item.matches` | 1 Parter | zapala lampę na haku | wymagany (nie zużywają się) |
| Nafta | `item.kerosene` | 2 Magazyn (półki) | zbiornik wielkiej lampy na 10 | wymagany |
| Lina | `item.rope` | 2 Magazyn (pętla) | przypięcie na galerii na 9 | opcjonalny |

## Warunki

- **Schody:** `light.2` i `item.kerosene`.
- **Ukończone:** `light.2`, `item.kerosene`, `item.rope` (gra.md: „+ `item.rope`”).

## Proponowana kolejność

1. **Lampa na haku** — najbliższy cel z zapałkami, pierwsze światło piętra
   (wielka chwila z gra.md, punkt 4 nagród).
2. **Półki** — 5 przelotów, N-A-F-T-A; każda litera świeci stale po zaliczeniu.
   Strzałka Schodów miga, gdy nafta jest zebrana i światło już świeci.
3. **Wjazd na Schody** (`light.2` + nafta) — kulka wjeżdża przez otwór w suficie
   na piętro 3.

Poboczne, po drodze albo po Schodach: **liny** (3 przejazdy w 6 s), **worki**,
**mysz**. Liny są potrzebne do ukończenia piętra, więc gracz i tak wróci po nie.

## Czego nie zmieniać

- Przedmioty: id, skąd, do czego, status „na miejscu”.
- Flagi i liczniki: `light.2`, `item.kerosene`, `item.rope`, `f2.kerosene` (0..5),
  `f2.ropes`.
- Warunki: Schody = `light.2` + `item.kerosene`; ukończone = + `item.rope`.
- Tekst wstępu.
- Strony: wejście z lewej (dół), Schody po prawej (górny narożnik), właz u góry
  pośrodku. Zasada naprzemienności Schodów z gra.md.
- Kickback w lewym outlane; trzy szewrony przed Schodami.
- Reguły spadku i przelotu z gra.md („Wspinanie i spadanie”).

## Do potwierdzenia przez opus-keeper

- **Lina.** Na miejscu jest „opcjonalny”, a ukończenie wymaga `item.rope`. Przyjąłem:
  liny nie ma w warunku Schodów, jest w warunku ukończenia, a niepodniesiona lina
  zatrzymuje kulkę w przelocie (gra.md, „Przelot przez ukończone piętra”).
- Tekst podpowiedzi „hint” (45 s) nie jest w gra.md. Dopisze go haiku-lantern
  w `f02.md`, z tabelą odzewu.
