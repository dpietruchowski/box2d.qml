# DotMatrixDisplay — plan implementacji

Plan wdrożenia projektu z [dot-matrix-display.md](dot-matrix-display.md). Każdy
etap kończy się weryfikacją; następny zaczyna się dopiero po jej zaliczeniu.

## Ustalenia wstępne

- **Dwie wersje Qt, bez zmian w środowisku:** desktop Linux zostaje na
  systemowym Qt 6.4.2 (`/usr/lib/x86_64-linux-gnu/cmake/Qt6`), Android buduje się
  na Qt 6.10.3 (`/opt/Qt/6.10.3/android_arm64_v8a`). Kod używa tylko API
  dostępnego w 6.4 i musi kompilować się na obu bez `#if QT_VERSION`.
- **Tylko moduły Qt na licencji LGPLv3.** DMD używa wyłącznie Qt Core, Gui, Qml
  i Quick (te same, co reszta aplikacji), a testy — Qt Test. Nie dodajemy
  modułów dostępnych tylko na GPL lub licencji komercyjnej (np. Qt Shader
  Tools, Qt Quick 3D, Qt Charts, Qt Lottie). Przed dodaniem jakiegokolwiek
  innego modułu sprawdzić jego licencję w dokumentacji Qt
  (doc.qt.io → „Qt Licensing” / strona modułu), a w razie wątpliwości nie
  dodawać. Qt linkujemy dynamicznie (tak jak teraz na desktopie i Androidzie);
  statycznie linkujemy tylko własną bibliotekę `dmd/`.
- **Bez shaderów.** Na 6.4.2 nie ma `Qt6ShaderTools`/`qsb`, a gotowych `.qsb`
  z 6.10 nie commitujemy (starsze Qt może ich nie wczytać). Nie używamy też
  `MultiEffect` (od 6.5).
- **Rysowanie na CPU w trzech węzłach sceny**, a nie każdy punkt w
  rozdzielczości ekranu:
  1. tekstura logiczna `columns×rows` (1 piksel = 1 punkt, zgaszone punkty w
     `offColor`) w `QSGSimpleTextureNode` z filtrowaniem nearest;
  2. nad nią maska siatki (kształt punktu i odstępy) rysowana `QPainter`em
     raz przy zmianie rozmiaru, `dotDensity`, `dotGap` lub `dotShape`;
  3. na wierzchu rozmyta kopia tekstury z filtrowaniem liniowym i
     przezroczystością `glow` jako tania poświata (pod nieprzezroczystymi
     punktami nie byłoby jej widać).
- Tekstura jest aktualizowana tylko, gdy bufor punktów się zmienił (nowa
  klatka, krok przewijania, mignięcie), a nie co klatkę ekranu.
- W projekcie nie ma jeszcze testów. Dodajemy Qt Test (jest w systemowym 6.4.2)
  i narzędzie `dmdcheck`. Testy i `dmdcheck` nie budują się na Androidzie, ale
  biblioteka `dmd/` i komponent tak — **build na Androida jest częścią
  weryfikacji etapów 3, 6 i 7**, nie tylko desktop.
- Układ katalogów: biblioteka, fonty, testy i `dmdcheck` w `dmd/`; przykładowe
  sceny w `src/dmd/` (zgodnie z projektem).

## Etapy

### 0. Środowisko

Bez zmian w konfiguracji Qt. Sprawdzenie bazowego stanu przed kodem DMD.

**Weryfikacja:** bazowa gra buduje się i uruchamia w `build-desktop` (Qt 6.4.2)
oraz buduje się `build-android` (Qt 6.10.3).

### 1. Parser i model dokumentu

`DmdDocument` w nowej statycznej bibliotece `dmd/` (czysty C++/Qt Core+Gui, bez
QML): nagłówek, `size`, `fps`, `loop`, paleta, `frame`, `repeat`, `shift`,
`include`, `text`, `font`/`glyph`. Błędy i ostrzeżenia z numerem linii w formacie
`line 14: row has 15 dots, expected 16 (padded with '_')`. Limity: 256×128 punktów,
512 klatek. Narzędzie `dmdcheck plik.dmd` drukuje diagnostykę.

**Weryfikacja:** testy Qt Test (przykład ze specyfikacji, każdy rodzaj błędu i
ostrzeżenia, `repeat`/`shift`, `include`, limity) oraz `dmdcheck` uruchomiony na
plikach z celowymi błędami.

### 2. Fonty

Wbudowane `3x5`, `5x7`, `8x8` (ASCII 32–126) jako pliki `.dmd` w zasobach, plus
fonty własne ze ścieżki. Układ tekstu (szerokość, pozycjonowanie
`left`/`center`/`right`, `top`/`center`/`bottom`).

**Weryfikacja:** test ładowania (komplet znaków, spójne wymiary) i arkusz
wszystkich glifów wyrenderowany do PNG, który oglądam.

### 3. Rysowanie

Kompozytor warstw do bufora `columns×rows` i komponent `DotMatrixDisplay`
(`QQuickItem`): `dotDensity`, `columns`/`rows`, `dotGap`, `dotShape`, `offColor`,
`tint`, `brightness`, `glow`, `fillMode`, rysowany trzema węzłami opisanymi w
ustaleniach wstępnych.
`dmdcheck --png` zapisuje arkusz klatek.

**Weryfikacja:** zrzut z `grabWindow` (platforma `offscreen`) do PNG, oglądany dla
kształtów, odstępów, poświaty i trybów `fillMode`; build na Androida; licznik
pokazujący, że tekstura jest aktualizowana tylko przy zmianie bufora.

### 4. Zegar i API

Jeden zegar na komponent, oparty o czas. API: `show`, `showText`, `enqueue`,
`clear`; opcje `priority`, `loops`, `interrupt`; `background`; sygnały
`sceneStarted`, `sceneFinished`, `parseError`; zmienne `{score}`; przewijanie
(całe punkty), `blink`, `from`/`to`, `loop`, `gap`; `playing`.

**Weryfikacja:** testy na deterministycznym zegarze (kolejność scen, priorytety,
powrót do tła, liczba przejść, przewijanie) oraz zrzuty kolejnych klatek.

### 5. Przykładowe sceny

`src/dmd/`: logo, „BALL LOST”, „JACKPOT”, wynik, w zasobach Qt (`qrc:/dmd/...`).

**Weryfikacja:** `dmdcheck` na każdym pliku bez błędów i ostrzeżeń oraz zrzuty.

### 6. Integracja z `PinballGame`

Panel zastępuje tekstowy HUD u góry: wynik jest sceną tła, a zdarzenia (start
kuli, zmiana poziomu, mnożnik, utrata kuli, koniec gry) wchodzą jako sceny
tymczasowe.

Jeden panel u góry (otwarta decyzja z projektu rozstrzygnięta minimalnie);
panele w sekcjach `SectionFire`/`SectionIce` nie wchodzą w ten zakres.

**Weryfikacja:** pełny build desktop i Android, zrzuty z uruchomionej gry (start,
gra, zdarzenie, koniec gry); sprawdzenie, że rozgrywka i FPS nie ucierpiały.

### 7. Domknięcie

Wszystkie testy, build desktop i build `build-android` (faktyczny build, nie
tylko spójność CMake), przegląd `find_package`/`target_link_libraries` pod kątem
modułów spoza LGPL, a dokument projektu uzupełniony o odstępstwa od
pierwotnego projektu, w tym nowe polecenie `duration` i domyślne `loop 1`.

## Decyzje przy nieostrych miejscach specyfikacji

- Własna paleta **rozszerza** domyślną zamiast ją zastępować.
- `shift` zmienia położenie klatki (`x`/`y`), a nie przepisuje siatkę.
- Komentarze: `#` tylko w kolumnie 0 poza siatką i paletą, `//` na końcu linii
  poza cudzysłowami; wewnątrz siatki nie ma komentarzy.
- `gap` domyślnie równa się rozmiarowi panelu wzdłuż osi przewijania, czyli
  kolejna kopia wchodzi dopiero po wyjściu poprzedniej.
- Nowe polecenie `duration ms` (i opcja `duration`), żeby statyczne sceny
  zdarzeń kończyły się same.
- `loop` pliku domyślnie `1`; opcja `loops` w API ma pierwszeństwo, a `-1` lub `0`
  oznacza w nieskończoność.
- Zamiast GIF-a `dmdcheck` zapisuje PNG z arkuszem klatek (Qt nie koduje GIF-ów).
- Pomijamy tryb 16 poziomów jasności z sekcji „Otwarte decyzje”.
- Scena bez końca (statyczna, bez `duration`, albo z `loop 0`) ustępuje każdej
  nowej scenie o tym samym lub wyższym priorytecie — także z `enqueue` — żeby nie
  blokować kolejki na zawsze.
- Panel przerysowuje się dokładnie wtedy, gdy obraz może się zmienić (granica
  klatki, krok przewijania, mignięcie, `from`/`to`, koniec sceny), a nie w stałym
  rytmie. Długość sceny liczy się od nowa przy zmianie `variables` i rozmiaru
  panelu.
- Dokumenty z zasobów Qt (`qrc:`) są cache'owane w komponencie; pliki z dysku
  czytane są za każdym razem, żeby edycja była widoczna od razu.
- HUD gry ma stałą rozdzielczość 96×16 punktów; wszystkie komunikaty gry idą
  wyłącznie na panel (stary napis na stole usunięty).
