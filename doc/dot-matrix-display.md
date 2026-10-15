# DotMatrixDisplay — projekt komponentu

Panel w stylu wyświetlacza DMD z automatów pinballowych: siatka świecących
punktów, na której można pokazać obrazek, animację albo tekst (statyczny lub
przewijany). Ten dokument to projekt — implementacja należy do osobnego zadania.

## Nazwa

- Komponent QML: **`DotMatrixDisplay`** (w kodzie i rozmowie skrót **DMD**).
- Format plików: **DMD Text**, rozszerzenie **`.dmd`**.

Nazwa pochodzi wprost z pinballa (dot matrix display), więc pasuje do projektu
i od razu mówi, czym jest panel.

## Parametry komponentu

Komponent rozdziela dwie rzeczy: rozmiar na ekranie (`width`, `height`) i
rozdzielczość logiczną (ile punktów mieści się w panelu).

| Właściwość      | Typ    | Domyślnie   | Opis |
|-----------------|--------|-------------|------|
| `width`, `height` | real | —           | Rozmiar panelu w pikselach ekranu (zwykłe właściwości Item). |
| `dotDensity`    | real   | `8`         | Gęstość: ile pikseli ekranu przypada na jeden punkt. Z niej wynika rozdzielczość: `columns = floor(width / dotDensity)`, `rows = floor(height / dotDensity)`. |
| `columns`, `rows` | int  | wyliczane   | Rozdzielczość logiczna. Można ustawić jawnie — wtedy wygrywa nad `dotDensity`, a punkty skalują się do rozmiaru panelu. Tylko do odczytu, gdy nieustawione. |
| `dotGap`        | real   | `0.2`       | Odstęp między punktami jako ułamek rozmiaru punktu (0 = jednolity obraz pixel-art, 0.2 = klasyczny DMD). |
| `dotShape`      | enum   | `Round`     | `Round` lub `Square`. |
| `offColor`      | color  | `#1a0d00`   | Kolor zgaszonego punktu (widoczna „siatka” jak na prawdziwym DMD). |
| `tint`          | color  | `transparent` | Opcjonalne zabarwienie monochromatyczne (np. `#ff8800` = klasyczny pomarańczowy DMD). Przezroczysty = pełny kolor z palety. |
| `brightness`    | real   | `1.0`       | Globalna jasność 0..1 (fade in/out). |
| `glow`          | real   | `0.3`       | Siła poświaty wokół zapalonych punktów (0 = brak). |
| `smoothScale`   | bool   | `false`     | Zawsze `false` dla pixel artu — skalowanie metodą najbliższego sąsiada. |
| `source`        | url    | `""`        | Plik `.dmd` do pokazania od razu. |
| `playing`       | bool   | `true`      | Pauza/wznowienie animacji i przewijania. |
| `background`    | url    | `""`        | Scena „tła”, do której panel wraca po zakończeniu sceny tymczasowej (np. wynik). |

Gdy obrazek ma inny rozmiar niż panel, decyduje `fillMode`: `Center` (domyślnie,
bez skalowania), `Fit` (całkowita wielokrotność, jeśli się mieści), `Stretch`
(najbliższy sąsiad), `Tile`.

## API

```
show(source, options)       // pokazuje plik .dmd lub tekst inline w formacie DMD Text
showText(text, options)     // skrót: tekst bez pliku; options jak w poleceniu `text` niżej
enqueue(source, options)    // dodaje scenę do kolejki
clear()                     // gasi panel i czyści kolejkę
```

`options`: `priority` (int), `loops` (int, `-1` = w nieskończoność),
`interrupt` (bool — przerywa bieżącą scenę o niższym priorytecie).

Sygnały: `sceneStarted(name)`, `sceneFinished(name)`, `parseError(line, message)`.

Kolejka z priorytetami jest potrzebna w pinballu: wynik jest tłem, a zdarzenia
(„JACKPOT”, „BALL LOST”) wchodzą na chwilę i panel wraca do tła.

## Format DMD Text (`.dmd`)

### Założenia: dlaczego taki format jest przyjazny dla LLM

1. **Czysty tekst, jeden znak = jeden punkt.** Obraz widać w samym pliku,
   model „rysuje” go wiersz po wierszu, a człowiek od razu go czyta i poprawia.
2. **Bez binariów, base64 i kompresji RLE.** Modele mylą się przy liczeniu i
   kodowaniu; dosłowna siatka eliminuje tę klasę błędów.
3. **Rozmiar deklarowany jawnie** (`size 32x16`). Parser porównuje go z siatką
   i zgłasza dokładny błąd z numerem linii — model dostaje informację zwrotną,
   którą umie wykorzystać do poprawki.
4. **Mało składni.** Słowo kluczowe na początku linii, argumenty `klucz=wartość`.
   Bez nawiasów, przecinków i cudzysłowów (poza tekstem), więc nie ma czego
   niedomknąć.
5. **Komentarze** (`#` na początku linii poza siatką, oraz `//`) — model może
   opisać, co rysuje, co poprawia jakość wyniku.
6. **Parser tolerancyjny tam, gdzie to bezpieczne:** krótszy wiersz dopełnia
   się przezroczystością, dłuższy przycina — obie sytuacje dają ostrzeżenie, nie
   błąd. Błędem jest tylko nieznany znak palety albo nieznane polecenie.
7. **Animacja jako kolejne klatki tego samego rodzaju** — bez delt i
   skomplikowanych transformacji, ale z kilkoma prostymi skrótami (`repeat`,
   `shift`), których model łatwo użyje poprawnie.

### Struktura pliku

```
dmd 1                      // nagłówek z wersją formatu, zawsze pierwsza linia
name pacman                // opcjonalna nazwa (trafia do sygnałów)
size 16x16                 // szerokość x wysokość klatki w punktach
fps 8                      // domyślne tempo animacji (domyślnie 10)
loop 0                     // 0 = w nieskończoność, N = liczba powtórzeń

palette
  . off                    // zgaszony punkt (offColor)
  _ none                   // przezroczysty: widać warstwę pod spodem
  Y #ffd800
  W #ffffff
  K #000000
end

frame                      // klatka 1, czas = 1/fps
.....YYYYYY.....
...YYYYYYYYYY...
..YYYYYYYYYYYY..
.YYYYYYKYYYYYY..
.YYYYYYYYYYY....
YYYYYYYYYY......
YYYYYYYY........
YYYYYYYYYY......
.YYYYYYYYYYY....
.YYYYYYYYYYYYY..
..YYYYYYYYYYYY..
...YYYYYYYYYY...
.....YYYYYY.....
................
................
................
end

frame ms=250               // klatka z własnym czasem trwania
...
end
```

### Paleta

- Każdy wpis: `<znak> <kolor>`. Kolor to `#rrggbb`, `#aarrggbb`, nazwa koloru
  Qt albo `off` / `none`.
- Znaki: dowolny drukowalny ASCII poza spacją (spacja jest zarezerwowana, żeby
  wcięcia i białe znaki na końcu linii nigdy nie zmieniały obrazu).
- Brak sekcji `palette` → paleta domyślna, którą model może używać bez
  deklarowania:

| Znak | Kolor | Znak | Kolor |
|------|-------|------|-------|
| `.`  | off   | `_`  | none  |
| `#`  | kolor bazowy (`tint` lub biały) | `+` | 50% bazowego |
| `-`  | 25% bazowego | `R` `G` `B` | czerwony, zielony, niebieski |
| `Y` `O` `W` | żółty, pomarańczowy, biały | `C` `M` `K` | cyjan, magenta, czarny |

  Znaki `# + -` dają klasyczny monochromatyczny DMD z trzema poziomami jasności.

### Polecenia klatek

| Polecenie | Znaczenie |
|-----------|-----------|
| `frame [ms=N] [x=N y=N]` … `end` | Siatka punktów. `x`/`y` przesuwają klatkę na panelu. |
| `repeat N [ms=N]` | Powtarza poprzednią klatkę (np. pauza w animacji). |
| `shift dx=N dy=N [count=N] [ms=N]` | Nowa klatka = poprzednia przesunięta; `count` tworzy N klatek. Pozwala zrobić ruch bez przepisywania siatki. |
| `include plik.dmd` | Wstawia klatki z innego pliku (np. wspólne sprite’y). |

### Warstwy i tekst

Scena może składać się z kilku warstw rysowanych w kolejności zapisu. Klatki
(`frame`) tworzą warstwę obrazu; tekst jest osobną warstwą:

```
text "JACKPOT" font=5x7 color=Y x=center y=4
text "EXTRA BALL AWARDED" font=5x7 color=# y=bottom scroll=left speed=40 loop=2
```

Argumenty `text`:

| Argument | Wartości | Opis |
|----------|----------|------|
| `font`   | `3x5`, `5x7`, `8x8`, ścieżka `.dmd` | Wbudowane fonty bitmapowe albo własny. |
| `color`  | znak palety lub `#rrggbb` | |
| `x`, `y` | liczba, `left`/`center`/`right`, `top`/`center`/`bottom` | |
| `scroll` | `none`, `left`, `right`, `up`, `down` | Przewijanie. |
| `speed`  | punkty na sekundę (domyślnie 30) | |
| `loop`   | `0` = bez końca, N = liczba przejść | Scena kończy się po ostatnim przejściu. |
| `blink`  | ms | Miganie (włącz/wyłącz co N ms). |
| `gap`    | punkty | Odstęp między powtórzeniami przy przewijaniu w pętli. |
| `from`, `to` | ms od początku sceny | Kiedy warstwa jest widoczna (proste timeline’y). |

Tekst przewija się do momentu, gdy cały zniknie za krawędzią; dopiero wtedy
liczy się jedno przejście. W tekście `{score}`, `{ball}` itd. to zmienne
podstawiane z QML (`variables: { "score": game.score }`), więc wynik nie wymaga
generowania pliku przy każdej zmianie.

### Fonty

Font to plik w tym samym formacie, gdzie zamiast `frame` jest `glyph`:

```
dmd 1
font 5x7
glyph A
.###.
#...#
#...#
#####
#...#
#...#
#...#
end
```

Dzięki temu model generuje fonty tym samym narzędziem co obrazki. Wbudowane
fonty `3x5`, `5x7`, `8x8` obejmują co najmniej ASCII 32–126.

### Przykład pełnej sceny

```
dmd 1
name jackpot
size 128x32
fps 12
loop 3

palette
  . off
  # #ff8800
  + #804400
end

// gwiazdka migająca w lewym rogu
frame x=2 y=8
..#..
.###.
#####
.###.
..#..
end
frame x=2 y=8
.....
..+..
.+++.
..+..
.....
end

text "JACKPOT" font=8x8 color=# x=center y=4 blink=300
text "SCORE {score}" font=3x5 color=+ y=bottom scroll=left speed=40 from=1000
```

## Zasady walidacji

- Pierwsza linia musi być `dmd 1`.
- `size` obowiązkowe dla plików z `frame`; maks. 256x128 punktów, maks. 512
  klatek na plik.
- Każdy błąd i ostrzeżenie: numer linii + krótki opis zrozumiały dla człowieka
  i modelu, np. `line 14: row has 15 dots, expected 16 (padded with '_')`.
- Do repo dołączyć narzędzie CLI/test (`dmdcheck plik.dmd`), które waliduje plik
  i opcjonalnie renderuje go do PNG/GIF — model generujący obrazki może wtedy
  sam sprawdzić wynik.

## Wskazówki implementacyjne

- Parser i model sceny w C++ (`DmdDocument`, `DmdScene`), rejestrowane w QML
  jako `DotMatrixDisplay` (QQuickItem).
- Rendering: bufor punktów `columns x rows` jako mała tekstura (`QImage`,
  aktualizowana przy zmianie klatki), a wygląd punktów (kształt, odstęp,
  poświata, `offColor`) w jednym `ShaderEffect`/materiale. Koszt rysowania nie
  zależy wtedy od liczby punktów.
- Zegar animacji jeden na komponent, oparty o czas, nie o liczbę ticków —
  przewijanie ma płynąć tak samo przy 30 i 120 Hz.
- Przewijanie liczone w całych punktach (bez subpikseli), zgodnie z estetyką DMD.
- Pliki `.dmd` ładowane z zasobów Qt (`qrc:/dmd/...`) i z systemu plików.
- Katalog z przykładami: `src/dmd/` (logo, „BALL LOST”, „JACKPOT”, wynik).

## Otwarte decyzje

- Czy panel ma być jeden (nad stołem) czy kilka mniejszych w sekcjach
  (`SectionFire`, `SectionIce`) — komponent wspiera obie opcje.
- Czy poza paletą RGB wspierać tryb ściśle monochromatyczny z 16 poziomami
  jasności (znaki `0`–`9`, `a`–`f`), jak w prawdziwych DMD.

## Stan implementacji i odstępstwa od projektu

Komponent jest zaimplementowany (biblioteka `dmd/`, import `Dmd 1.0`, sceny w
`src/dmd/`, panel w `PinballGame`). Plan wdrożenia: [dot-matrix-display-plan.md](dot-matrix-display-plan.md).
Rozstrzygnięcia otwartych decyzji: jeden panel nad stołem; tryb 16 poziomów
jasności pominięty.

Odstępstwa od pierwotnego projektu:

- **Rendering bez shaderów.** Zamiast `ShaderEffect` panel to trzy węzły sceny
  (tekstura punktów, poświata, maska siatki rysowana `QPainter`em). Powód: Qt
  6.4 na desktopie nie ma Qt Shader Tools, a komponent ma działać na obu
  wersjach Qt. Tekstura jest wysyłana na GPU tylko, gdy bufor punktów się zmienił.
- **Nowe polecenie `duration ms`** — czas trwania sceny statycznej (sceny
  zdarzeń kończą się same). W `showText` odpowiada mu opcja `duration`.
- **`loop` pliku domyślnie `1`**; opcja `loops` w API ma pierwszeństwo, a `-1`
  lub `0` oznacza bez końca. Scena bez żadnego ograniczenia czasu (statyczna,
  bez `duration`) trwa, dopóki jej nic nie zastąpi.
- **Kolejka i priorytety.** `show` ma domyślnie `interrupt: true`, `enqueue`
  `false`. Przerwać można tylko scenę o ściśle niższym priorytecie; scena o
  równym priorytecie czeka w kolejce (kolejność: priorytet malejąco, potem
  FIFO). Przerwana scena nie wraca. `clear()` kończy bieżącą scenę, czyści
  kolejkę i wraca do `background`. Sceny tła nie emitują `sceneStarted` ani
  `sceneFinished`.
- **`source`** to scena pokazywana od razu i bez końca (`loops: -1`).
- **`playing: false`** zatrzymuje zegar komponentu; `advance(ms)` przesuwa go
  ręcznie (używane w testach).
- **Własna paleta rozszerza domyślną**, a nie zastępuje jej.
- **`shift`** zmienia położenie klatki (`x`/`y`), nie przepisuje siatki.
  Klatka z `x`/`y` jest sprite'em o rozmiarze wynikającym z jej siatki. Klatka
  bez `ms` po `repeat`/`shift` dziedziczy tempo poprzedniej.
- **Komentarze:** `#` tylko w kolumnie 0 poza siatką i paletą, `//` na końcu
  linii poza cudzysłowami; w siatce komentarzy nie ma.
- **`gap`** przewijania domyślnie równa się rozmiarowi panelu na osi
  przewijania.
- **Fonty:** w `3x5`, `5x7` i `8x8` małe litery rysują się jak wielkie; układ
  tekstu jest proporcjonalny (puste kolumny glifu są przycinane, odstęp 1
  punkt, spacja ma zadeklarowaną szerokość). `8x8` to pogrubiony, rozciągnięty
  `5x7`.
- **Scena z `size`** rysuje się na płótnie tego rozmiaru, mapowanym na panel
  przez `fillMode` (`Center`, `Fit`, `Stretch`, `Tile`); tekst bez `size`
  rysuje się wprost na panelu.
- **`include`** bez własnego `size` w hoście bierze rozmiar dołączonego pliku.
- **`dmdcheck`** zapisuje PNG (`--png`, `--time`, `--panel`, `--scale`,
  `--var`) i arkusz glifów (`--sheet`) zamiast GIF-a — Qt nie koduje GIF-ów.
  `--strict` traktuje ostrzeżenia jak błędy.
- **Testy i `dmdcheck` budują się tylko na desktopie**; biblioteka `dmd/` i
  komponent budują się też na Androidzie. Zależności: wyłącznie Qt Core, Gui,
  Qml i Quick (LGPL) oraz Qt Test do testów.
