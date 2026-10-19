# Jak testujemy stół (proces wielokrotnego użytku)

Lekcja z pierwszej gry: przez wiele godzin bot liczył drenaże i trafienia, a nikt
nie patrzył na grę oczami gracza. Właściciel zobaczył przy pierwszym uruchomieniu
to, czego statystyki nie złapały. Testujemy to, co widzi gracz, a nie tylko
statystyki bota.

Część 1 jest ogólna i działa dla każdej następnej gry. Część 2 zbiera ustawienia
Latarnika.

## 1. Proces

### 1.1 Zasada

Każda zmiana, która trafia do właściciela, przechodzi przez cztery niezależne
oceny. Żadna nie wystarcza sama.

| Ocena | Kto | Wejście | Wyjście |
|---|---|---|---|
| A. Czujki | kod, bez modelu | zdarzenia i tor z nagrania | `sentinels.md`, PASS/FAIL |
| B. Oko gracza | Haiku | `sheet.png` (i `review.gif`) | odpowiedzi tak/nie, własna ocena |
| C. Zdarzenia i tor kulki | Sonnet | `timeline.md`, `path.png`, `rating-c.md`, `trace` | analiza przepływu gry |
| D. Synteza | Opus | A + B + C + ocena właściciela | werdykt i lista poprawek |

Ocena właściciela waży najwięcej. Gdy jej zdanie różni się od ocen modeli, wygrywa
jej zdanie, a różnicę zapisujemy jako błąd procesu do poprawy. Uwagi właściciela
trafiają do pliku uwag gry, odpowiedzi „co sądzisz?” do pliku ocen gry.

### 1.2 Nagranie

Nagrywa prawdziwa gra, a nie uproszczone narzędzie. `GameBot` jest korzeniem okna
w prawdziwej aplikacji i steruje tylko wejściem gracza (flippery, wyrzutnia,
potrząśnięcie). Nie ustawia stanu questów ani fizyki.

Komenda, z katalogu repozytorium, po zbudowaniu `build-desktop`:

    bash scripts/review/record.sh <run> [phone] [seed] [skill] [aim] [cradle]

| argument | znaczenie | domyślnie |
|---|---|---|
| `run` | nazwa przebiegu, katalog wyjściowy `tmp/review/<run>/` powstaje sam | wymagany |
| `phone` | `0`: okno 436x1180, `1`: okno telefonu 420x840 | `0` |
| `seed` | ziarno gry | `7` |
| `skill` | `weak`, `average` lub `good` | `average` |
| `aim` | `1`: bot celuje w bieżący cel | `0` (kąt losowy) |
| `cradle` | `1`: bot łapie kulkę spadającą na uniesioną klapkę | `0` |

`phone=1` (411x891 klatki) działa: nagranie `tmp/review/dry1p` przeszło do końca.
Dawny SIGSEGV w `QPainter::drawPixmap` już się nie pojawia. Do oceny używamy `0`,
bo telefon jest tylko innym oknem tej samej gry. Ten sam seed daje różne gry (fizyka
zależy od taktów zegara), więc wyniki zawsze porównujemy po kilku ziarnach.

Skrypt uruchamia aplikację z `QT_QPA_PLATFORM=offscreen`, świeżym
`XDG_CONFIG_HOME=tmp/review/<run>/xdg` (pierwsze uruchomienie, bez zapamiętanego
postępu) i argumentami GameBota:

    skill=<skill>,games=1,seed=<seed>,floor=1,speed=1,shots=0.25,trace=1,events=1,phone=<phone>,aim=<aim>,cradle=<cradle>,out=tmp/review/<run>

Opcje GameBota (`src/qml/tools/GameBot.qml`):

- `shots=<s>`: zapis klatki co `s` sekund do `<out>/shots/gNN-*.png` (0 wyłącza);
- `events=1`: zdarzenia gry z czasem i pozycją do `<out>/events-gNN.jsonl`;
- `trace=1`: pozycja i prędkość kulki 30 razy na sekundę do `<out>/trace-gNN.jsonl`;
- `games=<n>`, `seed=<n>` (ziarno pierwszej gry), `floor=<1..10>` (piętro startu),
  `speed=<n>` (mnożnik, do oceny używamy 1), `maxgame=<s>` (limit gry, 300);
- `out=<dir>` (domyślnie `tmp/gamebot`).

Kilka ziaren naraz:

    bash scripts/review/record_many.sh <tag> <phone> <seed> <seed> ...

Nagrywa po kolei `tmp/review/<tag>-s<seed>/`, a na końcu `scripts/review/summary.py`
pisze `tmp/review/<tag>-summary.md`: tabelę po runach i mediany.

Po nagraniu `scripts/review/make_review.py` składa pakiet w `tmp/review/<run>/`:

| plik | dla kogo | zawartość |
|---|---|---|
| `review.mp4` | właściciel | cała gra, 4 kl/s |
| `review.gif` | właściciel, Haiku | pierwsze 40 s, 360 px, 4 kl/s |
| `sheet.png` | B (Haiku) | 12 kadrów z podpisami (czas, zdarzenie) |
| `timeline.md` | C (Sonnet) | zdarzenia z czasem i pozycją, statystyki |
| `path.png` | C (Sonnet) | tor kulki: niebieski do czerwonego to czas, zielony start, biały koniec, czerwony X drenaż, magenta utrata, żółty nagroda |
| `sentinels.md` | A | wynik sześciu czujek, kod wyjścia 1 przy FAIL |
| `events-g01.jsonl`, `trace-g01.jsonl`, `shots/` | C, A | surowe dane |
| `run.log`, `timing.txt`, `box2d_app.log` | diagnoza | log przebiegu i część logu aplikacji z tego przebiegu |
| `crash.log` | diagnoza | tylko przy niezerowym kodzie wyjścia; nic go nie nadpisuje |

`t` w osi czasu i w zdarzeniach to sekundy od startu gry, ten sam zegar co w
`trace-g01.jsonl`.

Ścieżka na `path.png` jest rysowana na pierwszym kadrze. Położenie sceny bierze ze
zdarzenia `view` (pola `origin`, `right`, `up`, `fieldWidth`, `fieldTop`,
`floorHeight`), które zapisuje `GameBot.qml`, więc po zmianie geometrii stołu nic
nie trzeba poprawiać w skrypcie. Nagrania sprzed dodania `fieldWidth` i
`fieldTop` do `view` kończą się `KeyError` w `make_review.py`: nagraj je od nowa.
Na pierwszym kadrze (t około 1 s) stół jest jeszcze ciemny i bez klapek, więc takie
jest tło ścieżki.

Liczby nagród różnią się między plikami: `timeline.md` liczy każde zdarzenie
`item`/`lit`/`stairs`, a `rating-c.md` scala zdarzenia bliższe niż 0,25 s. Przy
raporcie podajemy liczby z `rating-c.md`.

Gdy aplikacja się wywróci, najpierw czytamy `tmp/review/<run>/crash.log` i
`box2d_app.log` (stderr, komunikaty `BOX2D ASSERTION`), dopiero potem poprawiamy.

### 1.3 A. Czujki (bez modelu)

`python3 scripts/review/sentinels.py tmp/review/<run>` (`make_review.py` robi to
sam) pisze `sentinels.md`. FAIL zatrzymuje dalsze oceny. Sześć czujek:

1. pusty stół: dwie próbkowane klatki nie mogą być w 97% jednego koloru (stół
   narysowany);
2. teleport: skok kulki między próbkami `trace` większy niż 40 px i 2,5 x
   prędkość x czas musi mieć zdarzenie wyjaśniające (`launch`, `lost`, `drain`,
   `climb`, `fall`, `start`);
3. utknięcie: zdarzenie `stuck` (kulka stoi dłużej niż 3 s poza dołkiem) to FAIL;
4. start: żaden `item`, `lit` ani `stairs` przed pierwszym `launch`;
5. crash: `run.log` kończy się linią `exit 0`;
6. rytm (WARN, nigdy FAIL): przerwa bez nagrody powyżej 20 s, mediana życia
   kulki od `launch` do `lost` poniżej 15 s albo pojedyncza kulka utracona
   w mniej niż 8 s po `launch`. Życie każdej kulki jest zawsze wypisane jako
   informacja.

Statyczne sprawdzenie układu (symbole zasłonięte przez elementy, linie strzału)
to osobne narzędzie `LayoutCheck`. Opis i komenda w `doc/latarnik/playtest.md`.

### 1.4 B. Oko gracza (Haiku)

Haiku dostaje `sheet.png` (i `review.gif`, jeśli potrafi go odczytać) oraz:

1. **stałe pytania** (tak/nie + numer kadru):
   - czy na pierwszym kadrze cokolwiek wygląda na już zdobyte?
   - czy widać, gdzie celować (ikony, strzałki)?
   - czy jakaś ikona jest zasłonięta przez element stołu?
   - czy kulka gdzieś utknęła albo zniknęła i pojawiła się gdzie indziej?
   - czy po zdobyciu czegoś widać wyraźną reakcję (światło, napis)?
   - czy jakiś kadr wygląda na błąd?
2. **pytania do konkretnej zmiany**, dopisane przez zlecającego;
3. **własna ocena**, 3–6 zdań: co byłoby fajne dla gracza, co nudne, co
   frustrujące, co bym poprawił. Do tego oceny 1–5: czytelność, emocje,
   uczciwość (czy porażka wygląda na moją winę).

Haiku ocenia to, co widać. Nie zgaduje przyczyn w kodzie.

### 1.5 C. Zdarzenia i tor kulki (Sonnet)

Sonnet liczy tabele i czyta pakiet z jednego lub kilku nagrań (np. 5 ziaren):

    python3 scripts/review/rate_c.py tmp/review/<run> [<run> ...] --pool tmp/review/<tag>-pool.md

To zapisuje `tmp/review/<run>/rating-c.md` (drenaże wg strefy i uczciwość, rytm,
postęp, sterowanie, martwy czas, odwiedziny) i przy kilku nagraniach tabelę
zbiorczą. Do tego czyta `timeline.md`, `path.png` i `trace-g01.jsonl`, i odpowiada:

- skąd kulka spada do drenażu (środek, lewy/prawy outlane) i z jakiego elementu
  tam trafiła; które drenaże są nieuczciwe;
- które cele są osiągane, a które nigdy (martwe strefy na mapie);
- rytm: nagrody na minutę, najdłuższa przerwa bez nagrody (cel: < 20 s);
- pętle i powtórki (kulka krąży w jednym miejscu, nudne odbicia);
- czy postęp piętra da się zrobić w jednej grze przeciętnemu graczowi.

### 1.6 D. Synteza (Opus)

Opus zestawia A, B, C i uwagi właściciela:

- gdzie oceny się zgadzają: pewne, do poprawy;
- gdzie się różnią: sprawdzić na nagraniu, zanotować, która ocena się myliła;
- werdykt: gotowe dla właściciela albo poprawki (konkretne, z nazwą elementu).

Do właściciela trafia `review.mp4` lub `review.gif`, 3–5 zdań podsumowania i
pytanie „co sądzisz?”. Jego odpowiedź idzie do pliku ocen gry.

### 1.7 Kiedy

- po każdej zmianie geometrii piętra: A + B (szybko, tanio);
- po skończeniu piętra: A + B + C + D, potem właściciel;
- co trzy piętra: przegląd całości (D) na nagraniu przejścia pięter po kolei.

### 1.8 Koszt i porządek

Plansza miniatur to jeden obrazek na grę. Ocena B dla 5 gier to około 15–20 tys.
tokenów Haiku. Ocena C pracuje na tekście i jednym obrazku mapy. Klatki, filmy i
logi leżą w `tmp/review/` i nie trafiają do repozytorium.

### 1.9 Przenoszenie na następną grę

Skrypty z `scripts/review/` zależą od trzech miejsc w kodzie gry:

1. `GameBot.qml` jako korzeń okna z zapisem klatek (`shots=`), zdarzeń (`events=`)
   i śladu kulki (`trace=`);
2. zdarzenie `view` z geometrią sceny (`origin`, `right`, `up`, `fieldWidth`,
   `fieldTop`, `floorHeight`), z którego `make_review.py` liczy położenie na kadrze;
3. nazwy zdarzeń, nagród i stref na początku `sentinels.py` i `rate_c.py`.

W nowej grze zmieniamy te trzy miejsca, a opis procesu w części 1 zostaje bez zmian.

## 2. Ustawienia Latarnika

- piętro startu `floor=1`, okno `phone=0` (436x1180);
- uwagi właściciela: `doc/latarnik/uwagi.md`, jego oceny: `doc/latarnik/oceny.md`;
- czego czujki nie sprawdzają, a Haiku pyta o to na pierwszym kadrze: piętro
  ciemne, schody zamknięte, żadna strzałka nie świeci, nic zdobytego;
- narzędzia pomocnicze i ich komendy: `doc/latarnik/playtest.md` (LayoutCheck,
  ShotMap, PlayBot, ShotTest).
