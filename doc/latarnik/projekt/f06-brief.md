# Piętro 6 — Warsztat (brief dla projektanta)

Źródło: `doc/latarnik/gra.md`, sekcja „6. Warsztat” i przedmioty. Brief nie zmienia
gra.md. Projekt piętra powstaje w `doc/latarnik/projekt/f06.md`.

**Wstęp (DMD):** „Warsztat. Pachnie olejem i żelazem.”

## Strony stołu

- **Wejście** (pas z dołu): lewa strona (piętro parzyste).
- **Schody** (wjazd w górę): prawa strona, w górnym narożniku, z przerwą na łuku.
- **Właz** (spadek z góry): u góry pośrodku.
- Flippery i proca na dole. Kickback (koło ratunkowe) w lewym outlane.
- Trzy szewrony przed wjazdem na Schody: zgaszone do `light.6`, potem
  `ChaseLights` w stronę wjazdu.

## Elementy

| Element | Typ (komponent) | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Lampa warsztatowa | tabliczka (`StandupTarget`) | lampa | z zapałkami zapala światło | `light.6` |
| Szpula knota | pętla (`LoopLane`), 3 przejazdy | szpula | rozwija knot | `f6.spool` |
| Nożyce | dziurka (`KickoutHole`) po szpuli | nożyce | odcinają knot | `f6.shears` |
| Imadło | rząd 5 lampek z biegnącym światełkiem + tabliczka; trafienie przy środkowej | imadło | dopasowuje knot, daje knot | `item.wick` |
| Narzędzia na ścianie | 3 zbijane tabliczki (`DropTarget`): młotek, obcęgi, śrubokręt | trzy narzędzia | dają oliwiarkę | `f6.hammer`, `f6.pliers`, `f6.screwdriver`, `item.oilcan` |
| Kowadło | metaliczny odbijacz (`Bumper`), „dzyń” | kowadło | klimat | — |

## Przedmioty

| Przedmiot | id | Skąd | Do czego | Na miejscu |
|---|---|---|---|---|
| Knot | `item.wick` | 6 Warsztat (imadło) | uchwyt knota na 10 | wymagany |
| Oliwiarka | `item.oilcan` | 6 Warsztat (narzędzia) | smarowanie mechanizmu na 8 | opcjonalny |

Zapałki (`item.matches`) zapalają lampę warsztatową.

## Warunki

- **Schody:** `light.6` i `item.wick`.
- **Ukończone:** + `item.oilcan`.

## Proponowana kolejność

1. **Lampa warsztatowa** — tabliczka z zapałkami, pierwsze światło piętra.
2. **Szpula → nożyce → imadło** — pętla rozwija knot, dziurka po szpuli odcina go,
   imadło dopasowuje i daje `item.wick`. To główna ścieżka do Schodów.
3. **Schody** (`light.6` + `item.wick`) — kulka wjeżdża na piętro 7.

Poboczne: **narzędzia** (3 zbijane tabliczki, oliwiarka), **kowadło** (klimat).

## Czego nie zmieniać

- Przedmioty: id, skąd, do czego, status „na miejscu”.
- Flagi: `light.6`, `f6.spool`, `f6.shears`, `item.wick`, `f6.hammer`,
  `f6.pliers`, `f6.screwdriver`, `item.oilcan`.
- Warunki: Schody = `light.6` + `item.wick`; ukończone = + `item.oilcan`.
- Teksty wstępu i komunikat imadła.
- Strony: wejście z lewej (dół), Schody po prawej (górny narożnik), właz u góry
  pośrodku.
- Kickback w lewym outlane; trzy szewrony przed Schodami.

## Ustalone

- **Kolejność szpula → nożyce → imadło** jest wymagana: imadło dopasowuje odcięty knot.
- **Łańcuch oliwiarki** (Warsztat 6 → Smarowanie 8) jest zamierzony, jak klucz.
- Tekst podpowiedzi „hint” (45 s) nie jest w gra.md. Dopisze go haiku-lantern
  w `f06.md`.
