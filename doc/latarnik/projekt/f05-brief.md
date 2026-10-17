# Piętro 5 — Pokój radiowy (brief dla projektanta)

Źródło: `doc/latarnik/gra.md`, sekcja „5. Pokój radiowy”. Brief nie zmienia
gra.md. Projekt piętra powstaje w `doc/latarnik/projekt/f05.md`.

**Wstęp (DMD):** „Radio szumi. Tylko odbiera — nadać nic się nie da.”

## Strony stołu

- **Wejście** (pas z dołu): prawa strona (piętro nieparzyste).
- **Schody** (wjazd w górę): lewa strona, w górnym narożniku, z przerwą na łuku.
- **Właz** (spadek z góry): u góry pośrodku.
- Flippery i proca na dole. Kickback (koło ratunkowe) w lewym outlane.
- Trzy szewrony przed wjazdem na Schody: zgaszone do `light.5`, potem
  `ChaseLights` w stronę wjazdu.

## Elementy

| Element | Typ (komponent) | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Lampa biurkowa | tabliczka (`StandupTarget`) | lampa biurkowa | z zapałkami zapala światło | `light.5` |
| Gałka strojenia | spinner (`Spinner`); każdy obrót przesuwa wskazówkę na DMD, wskazówka powoli wraca | gałka ze skalą | wskazówka w zakresie statku = fala złapana na 20 s | stan chwilowy |
| Słuchawki | dziurka (`KickoutHole`), aktywna przy złapanej fali; scena w DMD | słuchawki | „…mgła… nie widzimy brzegu… szukamy światła…” | `f5.headphones` |
| Telegraf | 3 tabliczki (`StandupTarget`), mrugają jak Morse; trafienie w kolejności | klucz telegraficzny | wysyła „Słyszę was”; opcjonalny | `f5.telegraph` |
| Kable | odbijacze (`Bumper`) z iskrą | błyskawica-kabel | klimat | — |

## Przedmioty

Brak przedmiotów do zebrania. Lampa biurkowa zużywa zapałki z Parteru
(`item.matches`, nie zużywają się).

## Warunki

- **Schody:** `light.5` i `f5.headphones`.
- **Ukończone:** to samo. Telegraf nie jest warunkiem (smaczek).

## Proponowana kolejność

1. **Lampa biurkowa** — tabliczka z zapałkami, pierwsze światło piętra.
2. **Gałka strojenia** — obroty przesuwają wskazówkę w stronę zakresu statku.
   Złapana fala trwa 20 s; to okno jest czasem na kolejny krok.
3. **Słuchawki** — dziurka aktywna przy złapanej fali; scena w DMD, `f5.headphones`.
4. **Schody** (`light.5` + `f5.headphones`) — kulka wjeżdża na piętro 6.

Poboczne: **telegraf** (3 tabliczki w kolejności Morse; wysyła „Słyszę was”;
smaczek, który w finale wydłuża ochronę kulek w multiballu do 40 s) i **kable**
(klimat).

## Czego nie zmieniać

- Flagi: `light.5`, `f5.headphones`, `f5.telegraph`.
- Warunki: Schody = `light.5` + `f5.headphones`; ukończone = to samo.
- Teksty wstępu, sceny słuchawek i tekst „Słyszę was”.
- Zakres wskazówki (statek = fala) i czas 20 s.
- Strony: wejście z prawej (dół), Schody po lewej (górny narożnik), właz u góry
  pośrodku.
- Kickback w lewym outlane; trzy szewrony przed Schodami.

## Ustalone

- **Okno 20 s.** Fala złapana na 20 s; słuchawki aktywne przez cały ten czas.
- Tekst podpowiedzi „hint” (45 s) nie jest w gra.md. Dopisze go haiku-lantern
  w `f05.md`.
