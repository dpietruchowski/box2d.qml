# Piętro 9 — Galeria (brief dla projektanta)

Źródło: `doc/latarnik/gra.md`, sekcja „9. Galeria” i przedmioty. Brief nie zmienia
gra.md. Projekt piętra powstaje w `doc/latarnik/projekt/f09.md`.

**Wstęp (DMD):** „Na zewnątrz. Wiatr wyje, deszcz bije o żelazo.”

## Strony stołu

- **Wejście** (pas z dołu): prawa strona (piętro nieparzyste).
- **Schody** (wjazd w górę, do laterny): lewa strona, w górnym narożniku, z przerwą
  na łuku.
- **Właz** (spadek z góry): u góry pośrodku.
- Flippery i proca na dole. Kickback (koło ratunkowe) w lewym outlane.
- Trzy szewrony przed wjazdem na Schody: zgaszone do `light.9`, potem
  `ChaseLights` w stronę wjazdu.

## Elementy

| Element | Typ (komponent) | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Przypięcie liną | dziurka (`KickoutHole`), aktywna z liną; bez: „Wiatr jest za silny. Bez liny ani kroku…”; przed przypięciem reszta piętra ciemna, podmuchy silniejsze | karabińczyk z liną | przypina kulkę | `f9.rope` (lina → użyta) |
| Latarnia sztormowa | tabliczka (`StandupTarget`), aktywna po przypięciu | latarnia sztormowa | z zapałkami zapala światło | `light.9` |
| Podmuchy | co 8–14 s wiatr spycha kulkę w bok; DMD 1,5 s wcześniej: „Nadchodzi podmuch…” | strzałki wiatru | — | — |
| Szyby laterny | 6 zbijanych tabliczek (`StandupTarget`), każda przeciera szybę z soli | szyba | — | `f9.pane1`…`f9.pane6` |
| Balustrada | metalowe odbijacze (`Bumper`), deszcz o żelazo | — | klimat | — |
| Błyskawice | stół na moment się rozjaśnia, potem grzmot | — | klimat | — |
| Mały flipper [nowe w gra.md] | krótki flipper w połowie wysokości, po stronie Schodów; ruszany tym samym wejściem co flipper po tej stronie | — | sięga górnych szyb | — |

## Przedmioty

| Przedmiot | id | Skąd | Do czego | Na miejscu |
|---|---|---|---|---|
| Lina | `item.rope` | 2 Magazyn (pętla) | przypięcie na galerii | opcjonalny |

Zapałki (`item.matches`) zapalają latarnię sztormową.

## Warunki

- **Schody (do laterny):** `f9.rope`, `light.9` i 6 szyb (`f9.pane1`…`f9.pane6`).
- **Ukończone:** to samo.

## Proponowana kolejność

1. **Przypięcie liną** — dziurka z liną; od tej chwili piętro przestaje być ciemne
   do końca, a podmuchy są silniejsze.
2. **Latarnia sztormowa** — tabliczka z zapałkami, `light.9`.
3. **Szyby** — 6 zbijanych tabliczek; górne sięga mały flipper.
4. **Schody** (`f9.rope` + `light.9` + 6 szyb) — kulka wjeżdża na piętro 10, do laterny.

Poboczne: **balustrada**, **błyskawice** (klimat), **podmuchy** (zmieniają
drogę kulki, nie są celem).

## Czego nie zmieniać

- Flagi: `f9.rope`, `light.9`, `f9.pane1`…`f9.pane6`.
- Warunki: Schody = `f9.rope` + `light.9` + 6 szyb; ukończone = to samo.
- Teksty wstępu, przypięcia („Wiatr jest za silny…”) i podmuchu.
- Mechanika podmuchów: co 8–14 s, z zapowiedzią 1,5 s.
- Strony: wejście z prawej (dół), Schody po lewej (górny narożnik), właz u góry
  pośrodku.
- Kickback w lewym outlane; trzy szewrony przed Schodami.

## Ustalone

- **Łańcuch liny** (Magazyn 2 → Galeria 9) jest zamierzony, jak klucz.
- **Mały flipper** [nowe] jest w zakresie.
- Tekst podpowiedzi „hint” (45 s) nie jest w gra.md. Dopisze go haiku-lantern
  w `f09.md`.
