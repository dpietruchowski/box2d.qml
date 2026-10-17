# Piętro 10 — Laterna, finał (brief dla projektanta)

Źródło: `doc/latarnik/gra.md`, sekcja „10. Laterna (finał)”, przedmioty, „Finał”
i „Nagrody za smaczki”. Brief nie zmienia gra.md. Projekt piętra powstaje w
`doc/latarnik/projekt/f10.md`.

**Wstęp (DMD):** „Laterna. Wielka lampa czeka, zimna i ciemna.”

**Brak Schodów.** Na laternie nie ma wjazdu w górę. Spadnięcie: w multiballu
dodatkowe kulki znikają, ostatnia spada na galerię (piętro 9).

## Strony stołu

- **Wejście** (pas z dołu): lewa strona (piętro parzyste), bez Schodów po
  przeciwnej stronie.
- **Właz** (spadek z góry): u góry pośrodku.
- Flippery i proca na dole. Kickback (koło ratunkowe) w lewym outlane.
- Mały flipper po lewej, w połowie wysokości (jak na galerii).
- Statek przy górnej krawędzi; płynie między 4 skałami z piętra 7.

## Elementy

| Element | Typ (komponent) | Symbol | Działanie | Flagi |
|---|---|---|---|---|
| Zbiornik lampy | dziurka (`KickoutHole`) z naftą | kanister | wlewa naftę | `f10.kerosene` |
| Uchwyt knota | dziurka (`KickoutHole`) z knotem | knot | zakłada knot | `f10.wick` |
| Wielka lampa | środkowa dziurka, aktywna po nafcie i knocie; z zapałkami | wielka lampa | zapala latarnię → finał | `light.10` |
| Soczewka | po zapłonie snop światła obraca się po stole | soczewka Fresnela | trafienie w oświetlony element = bonus | — |
| Mały flipper [nowe w gra.md] | jak na galerii, po lewej, w połowie wysokości | — | celowanie w statek | — |
| Statek | ruchomy cel (`Mover`) przy górnej krawędzi; po 6 trafieniach w oświetlony statek mija skały | statek | trafienia prowadzą go na bezpieczną wodę | `f10.ship` (0..6) |

## Przedmioty

| Przedmiot | id | Skąd | Do czego | Na miejscu |
|---|---|---|---|---|
| Zapałki | `item.matches` | 1 Parter | zapalają wielką lampę | wymagany |
| Nafta | `item.kerosene` | 2 Magazyn | zbiornik lampy | wymagany |
| Knot | `item.wick` | 6 Warsztat | uchwyt knota | wymagany |

## Warunki

- **Zapłon (finał):** `f10.kerosene`, `f10.wick`, zapałki → `light.10`.
- **Ocalenie (koniec finału):** `f10.ship` = 6.

## Proponowana kolejność

1. **Zbiornik lampy** — wlewa naftę (`f10.kerosene`).
2. **Uchwyt knota** — zakłada knot (`f10.wick`).
3. **Wielka lampa** — zapłon: stół gaśnie na sekundę i rozbłyska (`light.10`).
4. Finał: **multiball** (3 kulki, 20 s ochrony; 40 s przy telegrafie),
   **ocalenie** (6 trafień w statek) i **epilog** na DMD.

Kolejność 1 i 2 jest dowolna. Mały flipper i soczewka są po zapłonie.

## Czego nie zmieniać

- Flagi: `f10.kerosene`, `f10.wick`, `light.10`, `f10.ship` (0..6).
- Brak Schodów na laternie; spadnięcie w multiballu jak w gra.md.
- Kolejność finału: zapłon → multiball → ocalenie → epilog.
- Teksty wstępu i epilogu; nagrody za smaczki (telegraf 40 s, fotografie).
- Strony: wejście z lewej (dół), właz u góry pośrodku, mały flipper po lewej.
- Kickback w lewym outlane.

## Ustalone

- **Kickback zostaje** na laternie.
- **Brak strzałki Schodów.** Szewrony strzałek innych strzałów (zbiornik, knot,
  wielka lampa, statek) zostają: to wspólny kształt strzałki każdego strzału.
- Tekst podpowiedzi „hint” (45 s) nie jest w gra.md. Dopisze go haiku-lantern
  w `f10.md`.
