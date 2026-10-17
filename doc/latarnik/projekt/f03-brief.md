# Piętro 3 — Kuchnia (brief dla projektanta)

Źródło: `doc/latarnik/gra.md`, sekcja „3. Kuchnia” i zasady ochrony kulki, koła
ratunkowego oraz kota. Brief nie zmienia gra.md. Projekt piętra powstaje w
`doc/latarnik/projekt/f03.md`.

**Wstęp (DMD):** „Kuchnia. Piec wystygł, na stole stoi kubek.”

## Strony stołu

- **Wejście** (pas z dołu): prawa strona (piętro nieparzyste).
- **Schody** (wjazd w górę): lewa strona, w górnym narożniku, z przerwą na łuku.
  Naprzemienność z pasem wejścia piętra 2 (lewo) jest zachowana.
- **Właz** (spadek z góry): u góry pośrodku.
- Flippery i proca na dole. Kickback (koło ratunkowe) w lewym outlane.
- Trzy szewrony przed wjazdem na Schody: zgaszone do `light.3`, potem
  `ChaseLights` w stronę wjazdu.

## Elementy

| Element | Typ (komponent) | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Garnki | 3 odbijacze (`Bumper`); każde odbicie dokłada drewna, pasek na DMD | garnek | pełny pasek przy 12 | `f3.firewood` (0..12) |
| Piec | dziurka (`KickoutHole`), aktywna przy pełnym pasku | piec | z zapałkami rozpala piec = światło | `light.3` |
| Kubek | tabliczka (`StandupTarget`) | kubek | „Herbata dawno wystygła. Ktoś wyszedł w pośpiechu.” | `f3.mug` |
| Czajnik | dziurka po rozpaleniu pieca | czajnik | gwiżdże, ładuje ochronę kulki i koło ratunkowe | stan wachty, bez flagi |
| Kot | dziurka po rozpaleniu pieca, mruczenie | kot | kot zostaje towarzyszem na wyższych piętrach | `f3.cat` |

## Przedmioty

Brak przedmiotów do zebrania. Piec zużywa zapałki z Parteru (`item.matches`,
nie zużywają się).

## Warunki

- **Schody:** `light.3` i `f3.mug`.
- **Ukończone:** to samo (`light.3`, `f3.mug`).

## Proponowana kolejność

1. **Garnki** — 12 odbić wypełnia pasek na DMD. Pierwszy krok, który widać na
   stole, bo to najbliższy cel z prawego wejścia.
2. **Piec** — po pełnym pasku dziurka staje się aktywna; zapałki zapalają
   światło piętra (wielka chwila, gra.md punkt 4 nagród).
3. **Kubek** — tabliczka, `f3.mug`, warunek Schodów.
4. **Schody** (`light.3` + `f3.mug`) — kulka wjeżdża na piętro 4.

Poboczne, po rozpaleniu pieca: **czajnik** (ochrona kulki, stan wachty) i **kot**
(`f3.cat`, kot pojawia się później na każdym wyższym piętrze).

## Czego nie zmieniać

- Flagi i liczniki: `light.3`, `f3.firewood` (0..12), `f3.mug`, `f3.cat`.
- Warunki: Schody = `light.3` + `f3.mug`; ukończone = to samo.
- Tekst kubka i wstępu.
- Strony: wejście z prawej (dół), Schody po lewej (górny narożnik), właz u góry
  pośrodku.
- Kickback w lewym outlane; trzy szewrony przed Schodami.
- Reguły ochrony kulki (czajnik: 10 s, jeden ładunek, odnawiany ponownym
  trafieniem) i koła ratunkowego z gra.md.

## Do potwierdzenia przez opus-keeper

- Brak. Ustawienia zgodne z gra.md.
