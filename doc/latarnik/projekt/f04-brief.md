# Piętro 4 — Sypialnia (brief dla projektanta)

Źródło: `doc/latarnik/gra.md`, sekcja „4. Sypialnia”, przedmioty i kolumna
„Kot”. Brief nie zmienia gra.md. Projekt piętra powstaje w
`doc/latarnik/projekt/f04.md`.

**Wstęp (DMD):** „Pokój starego latarnika. Łóżko zasłane, budzik tyka.”

## Strony stołu

- **Wejście** (pas z dołu): lewa strona (piętro parzyste).
- **Schody** (wjazd w górę): prawa strona, w górnym narożniku, z przerwą na łuku.
- **Właz** (spadek z góry): u góry pośrodku.
- Flippery i proca na dole. Kickback (koło ratunkowe) w lewym outlane.
- Trzy szewrony przed wjazdem na Schody: zgaszone do `light.4`, potem
  `ChaseLights` w stronę wjazdu.

## Elementy

| Element | Typ (komponent) | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Lampka nocna | dziurka (`KickoutHole`) | lampka | z zapałkami zapala światło | `light.4` |
| Skrzynka pod łóżkiem | dziurka, scena w DMD | skrzynka z kłódką | z kluczem daje dziennik; bez: „Zamknięte. Gdzieś musi być klucz…” | `item.logbook` (klucz → użyty) |
| Fotografie | 4 tabliczki-ramki (`StandupTarget`), każda zdanie z życia latarnika | ramka | opcjonalne | `f4.photo1`…`f4.photo4` |
| Łóżko | 2 sprężyste odbijacze (`Bumper`), skrzypienie | łóżko | klimat | — |
| Budzik | spinner (`Spinner`), tyka i dzwoni | budzik | klimat | — |

## Przedmioty

| Przedmiot | id | Skąd | Do czego | Na miejscu |
|---|---|---|---|---|
| Klucz | `item.key` | 1 Parter | skrzynka pod łóżkiem daje dziennik | zużywa się (→ użyty) |
| Dziennik | `item.logbook` | 4 Sypialnia (skrzynka) | wyrwana kartka na 7 | wymagany |

Zapałki (`item.matches`) zapalają lampkę nocną.

## Warunki

- **Schody:** `light.4` i `item.logbook`.
- **Ukończone:** to samo.

## Proponowana kolejność

1. **Lampka nocna** — dziurka z zapałkami, pierwsze światło piętra.
2. **Skrzynka pod łóżkiem** — scena w DMD; z kluczem z Parteru daje dziennik
   (`item.logbook`). Bez klucza tylko podpowiedź „Gdzieś musi być klucz…”.
3. **Schody** (`light.4` + `item.logbook`) — kulka wjeżdża na piętro 5.

Poboczne: **fotografie** (4 tabliczki, każda zdanie; wszystkie cztery to nagroda
w epilogu, gra.md „Nagrody za smaczki”), **łóżko** i **budzik** (klimat).

## Czego nie zmieniać

- Przedmioty: id, skąd, do czego, status „na miejscu”.
- Flagi: `light.4`, `item.logbook`, `item.key` (zużycie przy skrzynce),
  `f4.photo1`…`f4.photo4`.
- Warunki: Schody = `light.4` + `item.logbook`; ukończone = to samo.
- Teksty wstępu, sceny w skrzynce i podpowiedzi „Gdzieś musi być klucz…”.
- Strony: wejście z lewej (dół), Schody po prawej (górny narożnik), właz u góry
  pośrodku.
- Kickback w lewym outlane; trzy szewrony przed Schodami.

## Ustalone

- **Klucz z Parteru.** Łańcuch Parter → 4 jest zamierzony: gracz wraca po klucz.
- Tekst podpowiedzi „hint” (45 s) nie jest w gra.md. Dopisze go haiku-lantern
  w `f04.md`.
