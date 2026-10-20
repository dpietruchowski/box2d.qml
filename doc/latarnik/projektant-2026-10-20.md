# Uwagi projektanta z 2026-10-20: ocena

Źródło: `tmp/beacon/design/Latarnik-menu-i-poprawki-stolow.pdf` (menu,
osiem wspólnych zasad, uwagi do każdego piętra, przed/po dla pięter 2, 4, 9).
Ocena opus-beacon, punkt po punkcie.

## Menu

| Uwaga | Decyzja |
|---|---|
| LED zawsze pomarańczowy, rozdział zmienia tło, podgląd i kolor START | przyjęte (zrobione) |
| Przesunięcie palcem zmienia rozdział | przyjęte |
| Ikony ustawień i wyników na LED | później, gdy będą te ekrany |
| Podgląd jako przyciemniona miniatura prawdziwego stołu | odrzucone na teraz: rysunek liniowy z ich własnej makiety czyta się od razu i pasuje do każdego motywu |
| Zablokowany rozdział: sepia, kłódka, START nieaktywny | później, przy drugim rozdziale |

## Wspólne zasady

| # | Uwaga | Decyzja |
|---|---|---|
| 1 | Cień pod każdą przeszkodą (4 px w prawo-dół, 40% czerni) | przyjęte, w zestawie (`PropArt`), sylwetka z `ColoredSvgProvider` |
| 2 | Dekor podłogi bez konturu, ok. 30% krycia | przyjęte częściowo: krycie w dół do ok. 0,3, rozmiar zostaje (właściciel lubi dywan, uwaga 28) |
| 3 | Procy: drewniany korpus, 3 mosiężne słupki, kremowa guma, błysk | przyjęte |
| 4 | Ściany 8–9 px, jeden typ słupka | przyjęte częściowo: drewniane bandy już są (uwaga 29), grubszy rysunek i jeden słupek |
| 5 | Rampy z drutu: cień i poprzeczki | przyjęte |
| 6 | Strzałki: jeden kształt, jeden kolor, stan jasnością | przyjęte: zawsze bursztyn, zgaszone widoczne, miga gdy cel, świeci po zaliczeniu |
| 7 | Fartuch na dole stołu z lampką ratowania | przyjęte, jeśli zmieści się pod flipperami bez zmiany fizyki |
| 8 | Jeden styl obiektów: kontur 2 px #E9D8B4, światło z lewej-góry | przyjęte stopniowo: cień od razu (pkt 1), płaskie ikony (kot, kubek, czajnik, mysz) przerysowane |

## Piętra

Przyjęte wszystkie uwagi z wyjątkiem:
- F1 dywan: przygaszony, ale zostaje tej wielkości.
- F4 pusta strefa po lewej, F8 pusto między lejkiem a dźwignią: później, razem
  z mechanikami (uwaga 31), bo to miejsce na nowy element.
- Kosze F3 przy lewej ścianie: bot nie widzi zablokowanej kulki (0 utknięć),
  więc tylko sprawdzenie, bez przesuwania.

Przesunięcia przeszkód (F2 kropki, F4 ramki, F9 okna) zmieniają tor kulki,
więc po każdym: LayoutCheck i bot jak dotąd.
