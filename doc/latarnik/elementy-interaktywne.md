# Elementy interaktywne stołu – założenia

Decyzja właściciela z 2026-10-19. Dotyczy **wszystkich pięter i wszystkich elementów**.
Przerobienie pięter według tych zasad to kolejne duże zadanie po optymalizacji wydajności.

## Wybrany model: hybryda
- Zwykły bumper może zostać zwykłym bumperem, bez misji i fabuły.
- Główne obiekty misji (skrzynia, beczka, lampa itd.) to fizyczne cele:
  warstwa graficzna (SVG) + osobny, niewidzialny kolider + animacje stanów.
- Element może mieć kilka obrazków SVG przełączanych stanem
  (np. skrzynia → pęknięta skrzynia → rozbita skrzynia).
- Symbole i nadruki na stole zostają jako **wskaźniki postępu**
  (podświetlają się, gdy misja jest aktywna lub częściowo zaliczona), bez kolizji.

Odrzucone:
- tylko nadruki plus osobne bumpery (gracz nie widzi związku);
- każdy symbol jako obiekt (stół zagracony).

## Budowa obiektu interaktywnego
- Grafika (SVG) i kolider to osobne elementy.
- Kolider ma prosty kształt: koło, prostokąt albo wypukły wielokąt.
  Bez kształtów wklęsłych, bo piłka się klinuje.
- Kolider jest równy grafice albo minimalnie mniejszy, nigdy wyraźnie większy.
  Piłka nie może odbijać się „od powietrza”.
- Każde trafienie daje wyraźny feedback: błysk, dźwięk, lekki shake, zmiana stanu grafiki.
- Postęp misji pokazują lampki przy obiekcie (np. 3 kropki pod skrzynią).

## Kolejność warstw (od dołu)
1. Stół i nadruki (tło, litery, symbole, lampki postępu): pod piłką.
2. Cele i obiekty kolizyjne (skrzynia, beczka, bumpery, ściany, flippery): pod piłką.
3. Piłka na poziomie stołu.
4. Rampy i druciane tory: nad piłką, gdy piłka jedzie pod nimi.
5. Piłka na rampie: po wjeździe na rampę przenoszona na tę warstwę.
6. Efekty (błyski, odłamki, iskry): na górze.

Wyjątki:
- Obiekt, do którego piłka „wpada” (lampa), jest nad piłką.
- Czysto dekoracyjne figurki, których piłka nie dotyka, mogą być nad piłką,
  ale nie mogą zasłaniać trasy piłki.

## Konkretne obiekty

### Lampa (wzór: brama zamku w Medieval Madness)
- Stoi na stole. Osobne kółko pod lampą znika.
- W podstawie lampy jest wyraźny wlot. Piłka wjeżdża do środka i znika
  (lampa jest rysowana nad piłką).
- Kolider obejmuje całą lampę oprócz wlotu, żeby piłka nie schowała się pod lampą bokiem.
- Wlot jest aktywny tylko po zdobyciu zapałek: wtedy świeci albo miga, a przy nim zapala się strzałka.
  Bez zapałek wlot jest ciemny.
- Po wjeździe: animacja zapalenia płomienia i blasku, po chwili lampa wyrzuca piłkę.

### Skrzynia
- Stoi na stole, piłka się od niej odbija (cel/tarcza).
  Rysowana pod piłką, kolider zgodny z obrysem.
- Lampki postępu pod skrzynią, stany zniszczenia w grafice.
- Opcjonalnie: po rozbiciu w jej miejscu otwiera się wlot (jak przy lampie) z nagrodą.

### Beczka
- Dziś jest niejednoznaczna, bo otaczające kółka i bumpery mylą. Do zmiany:
  - Beczka sama staje się celem. Otaczające bumpery usunąć lub odsunąć.
  - Lampki postępu jak przy skrzyni. Po ostatnim trafieniu beczka pęka z animacją.
  - Opcjonalnie beczka może mocno odbijać piłkę (jak bumper).

Wspólna zasada dla skrzyni i beczki: **uderz obiekt, zapal lampki, zniszcz go**.

## Jak zrobić obiekt: `TableProp`

Wzorzec to beczka na parterze (`src/qml/floors/Floor01GroundFloor.qml`,
`TableProp { id: barrel }`). Nowy obiekt robimy tak samo, kopiując ją.

### 1. Grafika: `src/art/<nazwa>.svg`
- Jeden plik na stan, np. `barrel.svg`, `barrel_cracked.svg`, `barrel_broken.svg`.
- Wolno używać wielu kolorów: to obiekt, a nie nadruk (`src/symbols` są jednokolorowe).
- `viewBox` w jednostkach stołu, w proporcji `artWidth:artHeight`.
- Ciemne drewno lub metal dostaje jasny obrys (`#D9C39A`), żeby był widoczny na ciemnym stole.

### 2. Kolider: `parts`
- Lista wypukłych wielokątów `{ points: [[x, y], …], radius: r }` we współrzędnych
  względem `position` (y w górę). Najwyżej 8 punktów na wielokąt.
- Koło to mały trójkąt z dużym `radius`.
- Kształt wklęsły (np. lampa z wlotem) rozbijamy na kilka wypukłych części.
- Sprawdzenie: `FloorShot` z argumentem `colliders=1` rysuje kolider na różowo;
  musi leżeć wewnątrz grafiki.

### 3. Postęp i stany
- `counter` to licznik w `Quest` (przeżywa wyładowanie piętra). W `floors.json`
  krok `{ "produces": "<counter>" }`, a następny krok wymaga `"<counter>>=N"`.
- `needed` to liczba trafień, `stageAt` to progi zmiany grafiki
  (beczka: `[3, 6]`, czyli cała → pęknięta po 3 → rozbita po 6).
- `breaks: true`: po ostatnim trafieniu kolider znika i piłka przejeżdża po szczątkach.
  `breaks: false`: obiekt zostaje, kolejne trafienia dają sygnał `knocked`.

### 4. Lampki postępu
- `lamps` to lista symboli (np. litery), pusta oznacza kropki.
- `lampLayout`: `"row"` (rząd pod obiektem, `lampCentre`, `lampSpacing`)
  albo `"arc"` (łuk pod obiektem, `lampRadius`, `lampSpan`).

### 5. Feedback (gotowy w komponencie)
- Błysk, odskok grafiki od piłki, „pop” zapalonej lampki, wibracja.
- Dźwięki `hitSound`, `stageSound`, `breakSound`, a przy rozbiciu drzazgi (`debrisCount`, `debrisColor`).
- `kickSpeed` > 0 sprawia, że obiekt odbija piłkę jak miękki bumper.

### 6. Piętro
Piętro dodaje tylko punkty i teksty przez sygnały:
- `struck(progress, at)`: każde trafienie;
- `stageReached(stage)`: zmiana grafiki;
- `completed()`: ostatnie trafienie.

Komponent sam woła `Quest.add` i `reportHit`, a `simulateHit()` działa w `QuestWalk` i `JourneyCheck`.

### 7. Test
`ElementCheck.qml` (sekcja `t.prop`) sprawdza:
- odbicie od kolidera;
- kopnięcie;
- zmianę grafiki;
- przelot przez rozbity obiekt.

Po przeróbce piętra uruchamiamy:
- `scripts/journey.py`;
- `LayoutCheck`;
- screen z `colliders=1`.

### Jeszcze nieobsługiwane
Rysowanie nad piłką (lampa, do której piłka wjeżdża). Piłki są dziś rysowane
nad całym piętrem. Do zrobienia przy lampie: osobna warstwa nad piłkami w `FloorStage`.
