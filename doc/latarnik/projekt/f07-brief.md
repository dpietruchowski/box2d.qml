# Piętro 7 — Pokój map (brief dla projektanta)

Źródło: `doc/latarnik/gra.md`, sekcja „7. Pokój map” i przedmioty. Brief nie zmienia
gra.md. Projekt piętra powstaje w `doc/latarnik/projekt/f07.md`.

**Wstęp (DMD):** „Mapy wybrzeża przypięte do ścian. Na stole kompas.”

## Strony stołu

- **Wejście** (pas z dołu): prawa strona (piętro nieparzyste).
- **Schody** (wjazd w górę): lewa strona, w górnym narożniku, z przerwą na łuku.
- **Właz** (spadek z góry): u góry pośrodku.
- Flippery i proca na dole. Kickback (koło ratunkowe) w lewym outlane.
- Trzy szewrony przed wjazdem na Schody: zgaszone do `light.7`, potem
  `ChaseLights` w stronę wjazdu.

## Elementy

| Element | Typ (komponent) | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Lampa nad stołem | tabliczka (`StandupTarget`) | lampa wisząca | z zapałkami zapala światło | `light.7` |
| Kompas | 4 tory N, E, S, W (`Rollover`); strzałka podświetla następny | róża wiatrów, litery w torach | 4 trafienia zaznaczają skały | `f7.compass` (0..4) |
| Wyrwana kartka | dziurka (`KickoutHole`), aktywna z dziennikiem; scena w DMD | kartka | „Zachorowałem. Schodzę do wioski po pomoc. Kto to czyta — zapal światło za mnie.” | `f7.page` (dziennik → użyty) |
| Igła kompasu [nowe w gra.md] | magnes (`Magnet`) pod różą wiatrów; łapie kulkę na 1 s i wypuszcza w stronę wskazanego toru | igła kompasu | pomaga celować w tory | — |
| Globus | spinner (`Spinner`) z szelestem | globus | klimat | — |
| Zwinięte mapy | miękkie odbijacze (`Bumper`) | zwój mapy | klimat | — |
| Luneta | wąska dziurka (`KickoutHole`) | luneta | „W oddali… słabe światła statku.” | — |

## Przedmioty

| Przedmiot | id | Skąd | Do czego | Na miejscu |
|---|---|---|---|---|
| Dziennik | `item.logbook` | 4 Sypialnia | wyrwana kartka na 7 | wymagany |

Zapałki (`item.matches`) zapalają lampę nad stołem.

## Warunki

- **Schody:** `light.7`, `f7.compass` = 4 i `f7.page`.
- **Ukończone:** to samo.

## Proponowana kolejność

1. **Lampa nad stołem** — tabliczka z zapałkami, pierwsze światło piętra.
2. **Kompas** — 4 trafienia w tory N-E-S-W w kolejności wskazanej strzałką;
   zaznaczają skały (`f7.compass` = 4).
3. **Wyrwana kartka** — dziurka z dziennikiem, scena w DMD, `f7.page`.
4. **Schody** (`light.7` + `f7.compass` = 4 + `f7.page`) — kulka wjeżdża na piętro 8.

Poboczne: **igła kompasu** (pomoc w celowaniu), **globus**, **zwinięte mapy**,
**luneta** (klimat).

## Czego nie zmieniać

- Flagi: `light.7`, `f7.compass` (0..4), `f7.page`.
- Warunki: Schody = `light.7` + `f7.compass` = 4 + `f7.page`; ukończone = to samo.
- Teksty wstępu, kartki i lunety.
- Strony: wejście z prawej (dół), Schody po lewej (górny narożnik), właz u góry
  pośrodku.
- Kickback w lewym outlane; trzy szewrony przed Schodami.

## Ustalone

- **Dziennik z Sypialni** (4 → 7) jest zamierzony, jak klucz.
- **Igła kompasu** [nowe] jest w zakresie.
- Tekst podpowiedzi „hint” (45 s) nie jest w gra.md. Dopisze go haiku-lantern
  w `f07.md`.
