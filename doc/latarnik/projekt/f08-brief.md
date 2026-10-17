# Piętro 8 — Pokój zegarowy (brief dla projektanta)

Źródło: `doc/latarnik/gra.md`, sekcja „8. Pokój zegarowy” i przedmioty. Brief nie
zmienia gra.md. Projekt piętra powstaje w `doc/latarnik/projekt/f08.md`.

**Wstęp (DMD):** „Mechanizm obrotu stoi. Nikt go nie nakręcał.”

## Strony stołu

- **Wejście** (pas z dołu): lewa strona (piętro parzyste).
- **Schody** (wjazd w górę): prawa strona, w górnym narożniku, z przerwą na łuku.
  Zębatki stoją tuż przy wjeździe; kulka przechodzi między nimi.
- **Właz** (spadek z góry): u góry pośrodku.
- Flippery i proca na dole. Kickback (koło ratunkowe) w lewym outlane.
- Trzy szewrony przed wjazdem na Schody: zgaszone do `light.8`, potem
  `ChaseLights` w stronę wjazdu.

## Elementy

| Element | Typ (komponent) | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Lampa przy mechanizmie | tabliczka (`StandupTarget`) | lampa | z zapałkami zapala światło | `light.8` |
| Smarowanie | dziurka (`KickoutHole`), aktywna z oliwiarką; bez: „Mechanizm zgrzyta. Trzeba go naoliwić…” | kropla oleju | naoliwia (oliwiarka → użyta) | `f8.oiled` |
| Korba | spinner (`Spinner`) po naoliwieniu; obroty napełniają pasek ciężarków | korba | pełny pasek przy 10 | `f8.weights` (0..10) |
| Dźwignia hamulca | tabliczka, aktywna przy pełnym pasku | dźwignia | zwalnia mechanizm | `f8.mechanism` |
| Zębatki | 2–3 kinematyczne koła zębate, kręcą się po uruchomieniu; wejście na Schody między nimi | koło zębate | jedyne piętro, które zmienia układ | — |
| Wahadło i dzwon [nowe w gra.md] | uwięziona kulka (`CaptiveBall`) w krótkim kanale; mocne trafienie wybija ją w dzwon, „bong” | wahadło | smaczek; każdy „bong” dokłada 1 do paska ciężarków | — |

## Przedmioty

| Przedmiot | id | Skąd | Do czego | Na miejscu |
|---|---|---|---|---|
| Oliwiarka | `item.oilcan` | 6 Warsztat | smarowanie mechanizmu na 8 | opcjonalny |

Zapałki (`item.matches`) zapalają lampę przy mechanizmie.

## Warunki

- **Schody:** `light.8` i `f8.mechanism`.
- **Ukończone:** to samo.

## Proponowana kolejność

1. **Lampa przy mechanizmie** — tabliczka z zapałkami, pierwsze światło piętra.
2. **Smarowanie** — dziurka z oliwiarką (`f8.oiled`).
3. **Korba** — spinner, 10 obrotów napełnia pasek ciężarków (`f8.weights` = 10).
4. **Dźwignia hamulca** — tabliczka, aktywna przy pełnym pasku; ustawia
   `f8.mechanism`.
5. **Schody** (`light.8` + `f8.mechanism`) — kulka wjeżdża na piętro 9, między
   zębatkami.

Poboczne: **wahadło i dzwon** (smaczek, dokłada do paska ciężarków), **zębatki**
(klimat i ruch na drodze do Schodów).

## Czego nie zmieniać

- Flagi: `light.8`, `f8.oiled`, `f8.weights` (0..10), `f8.mechanism`.
- Warunki: Schody = `light.8` + `f8.mechanism`; ukończone = to samo.
- Teksty wstępu, dziurki smarowania („Mechanizm zgrzyta…”) i dźwigni.
- Zębatki jako jedyne piętro ze zmiennym układem; wejście na Schody między nimi.
- Strony: wejście z lewej (dół), Schody po prawej (górny narożnik), właz u góry
  pośrodku.
- Kickback w lewym outlane; trzy szewrony przed Schodami.

## Ustalone

- **Łańcuch oliwiarki** (Warsztat 6 → Smarowanie 8) jest zamierzony, jak klucz.
- **Zębatki** ruszają po dźwigni (`f8.mechanism`).
- Tekst podpowiedzi „hint” (45 s) nie jest w gra.md. Dopisze go haiku-lantern
  w `f08.md`.
