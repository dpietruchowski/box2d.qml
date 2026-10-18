# Jak testujemy stół (proces wielokrotnego użytku)

Lekcja z Latarnika: przez wiele godzin bot liczył drenaże i trafienia, a nikt nie
patrzył na grę oczami gracza. Właścicielka zobaczyła przy pierwszym uruchomieniu
to, czego statystyki nie złapały: zapamiętany postęp (wszystko zebrane, strzałki
schodów świecą), przewijany stół i kulkę, która nagle „wyskakuje” (automatyczne
ratowanie). Ten dokument opisuje proces, który ma to wykluczyć w tej i w
następnej grze.

## Zasada

Każda zmiana, która trafia do właścicielki, przechodzi przez cztery niezależne
oceny. Żadna z nich nie wystarcza sama.

| Ocena | Kto | Wejście | Wyjście |
|---|---|---|---|
| A. Czujki | kod, bez modelu | log zdarzeń gry | PASS/FAIL listy niezmienników |
| B. Oko gracza | Haiku | plansza miniatur + krótki GIF, lista pytań | odpowiedzi tak/nie + własna ocena |
| C. Zdarzenia i tor kulki | Sonnet | oś czasu zdarzeń, mapa toru, statystyki | analiza przepływu gry |
| D. Synteza | Opus | A + B + C + uwagi właścicielki | werdykt i lista poprawek |

Ocena właścicielki (`doc/latarnik/oceny.md`) waży najwięcej. Gdy jej zdanie
różni się od ocen modeli, wygrywa jej zdanie, a różnicę zapisujemy jako błąd
procesu do poprawy.

## Nagranie

Nagrywa prawdziwa gra (`LighthouseGame`, domyślny korzeń aplikacji), a nie
uproszczone narzędzie:

- pierwsze uruchomienie: puste ustawienia (`XDG_CONFIG_HOME` w nowym katalogu
  `tmp/`), okno telefonu 420x840;
- bot steruje tylko wejściem gracza (flippery, wyrzutnia, potrząśnięcie); nie
  ustawia stanu questów ani fizyki, chyba że test tego wymaga i jest to opisane;
- prędkość 1x, klatka co 0,25 s, log zdarzeń z czasem i pozycją kulki.

Z jednego nagrania skrypt składa:

1. **mp4 / GIF dla właścicielki** (20–40 s, 4 kl/s, mały rozmiar);
2. **planszę miniatur dla Haiku**: siatka 12 kadrów z podpisem (czas, zdarzenie):
   start, wystrzał, każde zebranie, otwarcie schodów, 1 s przed utratą kulki,
   każda anomalia z czujek, reszta równomiernie;
3. **pakiet dla Sonneta**: oś czasu zdarzeń (tekst), mapa toru kulki (PNG),
   statystyki (czas gry, nagrody na minutę, najdłuższa przerwa bez zdarzenia,
   przyczyny drenaży).

Modele nie oglądają każdej klatki. Plansza miniatur to jeden obrazek na grę.

## A. Czujki (bez modelu)

Niezmienniki sprawdzane w każdym nagraniu, FAIL zatrzymuje dalsze oceny:

- start: nic nie zebrane, piętro ciemne, schody zamknięte, żadna strzałka nie świeci;
- cały stół widoczny, kamera nie przesuwa się na piętrze;
- kulka nie zmienia pozycji o więcej niż 40 px między klatkami fizyki bez
  zderzenia lub zdarzenia gry (teleport);
- kulka nie stoi dłużej niż 3 s poza dołkiem;
- brak crasha; przy crashu log zostaje zachowany (`tmp/review/<run>/crash.log`);
- ikony celów nie są zasłonięte (LayoutCheck).

## B. Oko gracza (Haiku)

Haiku dostaje planszę miniatur (i GIF, jeśli potrafi go odczytać) oraz:

1. **Stałe pytania** (tak/nie + numer kadru):
   - Czy na pierwszym kadrze cokolwiek wygląda na już zdobyte?
   - Czy widać, gdzie celować (ikony, strzałki)?
   - Czy jakaś ikona jest zasłonięta przez element stołu?
   - Czy kulka gdzieś utknęła albo zniknęła i pojawiła się gdzie indziej?
   - Czy po zdobyciu czegoś widać wyraźną reakcję (światło, napis)?
   - Czy jakiś kadr wygląda na błąd?
2. **Pytania do konkretnej zmiany**, dopisane przez zlecającego.
3. **Własna ocena**, swobodnie, 3–6 zdań: co byłoby fajne dla gracza, co nudne,
   co frustrujące, co bym poprawił. Do tego oceny 1–5: czytelność, emocje,
   uczciwość (czy porażka wygląda na moją winę).

Haiku ocenia to, co widać. Nie zgaduje przyczyn w kodzie.

## C. Zdarzenia i tor kulki (Sonnet)

Sonnet dostaje oś czasu, mapę toru i statystyki z kilku nagrań (np. 5 gier,
różne seedy) i odpowiada:

- skąd kulka spada do drenażu (środek, lewy/prawy outlane) i z jakiego elementu
  tam trafiła;
- które cele są osiągane, a które nigdy (martwe strefy na mapie);
- rytm: nagrody na minutę, najdłuższa przerwa bez zdarzenia (cel: < 20 s);
- pętle i powtórki (kulka krąży w jednym miejscu, nudne odbicia);
- czy postęp piętra (zbieranie → światło → schody) da się zrobić w jednej
  wachcie przeciętnemu graczowi.

## D. Synteza (Opus)

Opus zestawia A, B, C i uwagi właścicielki z `uwagi.md`:

- gdzie oceny się zgadzają → pewne, do poprawy;
- gdzie się różnią → sprawdzić na nagraniu, zanotować, która ocena się myliła;
- werdykt: gotowe dla właścicielki / poprawki (konkretne, z nazwą elementu).

Do właścicielki trafia: GIF lub mp4, 3–5 zdań podsumowania i jej pytanie
„co sądzisz?”. Jej odpowiedź idzie do `oceny.md`.

## Kiedy

- po każdej zmianie geometrii piętra: A + B (szybko, tanio);
- po skończeniu piętra: A + B + C + D, potem właścicielka;
- co trzy piętra: przegląd całości (D) na nagraniu przejścia pięter po kolei.

## Koszt

Plansza miniatur to jeden obrazek na grę. Ocena B dla 5 gier to około
15–20 tys. tokenów Haiku. Ocena C pracuje na tekście i jednym obrazku mapy.
Klatki i filmy leżą w `tmp/review/`, nie trafiają do repozytorium.
