# Projektowanie pięter — proces i zasady

Etap: **tylko szkice, zero implementacji**. Nikt nie zmienia kodu w `src/`.
Fabuła, przedmioty, flagi i warunki Schodów z `gra.md` zostają. Projektujemy
od nowa rozgrywkę: układ strzałów, elementy interaktywne, misje i odzew.
Piętra po kolei: następne dopiero po zatwierdzeniu bieżącego przez opus-keeper
i właściciela.

## Role

| Agent | Rola |
|---|---|
| sonnet-quill | **Projektant.** Pisze projekt piętra i rysuje szkic. Jedyny autor układu. |
| haiku-heron | **Weryfikator.** Sprawdza szkic według listy kontrolnej poniżej, odsyła projektantowi ponumerowane poprawki. Nie projektuje sam. |
| haiku-lantern | **Badacz i odzew.** Katalog wzorców z prawdziwych stołów; dla każdego piętra propozycje misji na start i tabela odzewu (światła, dźwięk, DMD, punkty). |
| opus-keeper | **Koordynator.** Zatwierdza albo odsyła listę poprawek. Pokazuje właścicielowi. |

## Po jednym elemencie (polecenie właściciela)

Piętro rośnie element po elemencie. Najpierw pusty stół bazowy (ściany,
flippery, proce, inlane/outlane — bez celów). Potem **jeden** element naraz,
w kolejności, którą ustala opus-keeper. Parter: **1. beczki**, potem kolejne
(skrzynia, lampa, drzwi, orbity/tory/odbijacze — kolejność potwierdzi
opus-keeper po zatwierdzeniu beczek). Następny element dopiero, gdy poprzedni
jest zatwierdzony przez opus-keeper i właściciela. Zatwierdzonych elementów
nie przesuwa się bez zgody opus-keeper.

## Obieg jednego elementu

**Decyzje (właściciel):** od Parteru elementy i piętra zatwierdza
**opus-keeper**, bez czekania na właściciela. Właściciel dostaje gotowe piętro
do wglądu. Następne piętro startuje zaraz po zatwierdzeniu bieżącego przez
opus-keeper. Wzorzec: Parter (`doc/latarnik/projekt/f01.md`).

**Tryb szybki (właściciel, obowiązuje):** sonnet-quill projektuje i renderuje
od razu, wysyła prosto do opus-keeper. Bez rundy pomysłów i bez weryfikatora.
Odzew dopisuje haiku-lantern po zatwierdzeniu szkicu. Poniższy pełny obieg
tylko na wyraźne polecenie opus-keeper.

1. haiku-lantern → sonnet-quill: 2–3 pomysły na ten element (mechanika, misja,
   odzew) z odwołaniem do wzorca z prawdziwego stołu.
2. sonnet-quill: sekcja elementu w `doc/latarnik/projekt/fNN.md` + szkic
   `tmp/visual-art/lNN/<element>-vN.png` (stół bazowy + zatwierdzone elementy
   + nowy) → haiku-heron.
3. haiku-heron: lista kontrolna → poprawki do sonnet-quill (maks. 3 rundy).
   Gdy wszystko PASS → informuje sonnet-quill.
4. haiku-lantern: tabela odzewu dla elementu (sekcja „Odzew”).
5. sonnet-quill → opus-keeper: ścieżka projektu + szkicu, wynik weryfikacji.
6. opus-keeper: OK albo ponumerowane poprawki (wracamy do 2), po OK pokazuje
   właścicielowi.
7. Po OK właściciela → następny element; po ostatnim → następne piętro.

## Szkielet stołu (punkt wyjścia, nie od zera)

- Dwa flippery, inlane + outlane po obu stronach, proce nad nimi.
- Lewa i prawa orbita (pętla wokół stołu) — wracają do flipperów przez inlane.
- Strzał środkowy (dziurka/scoop albo cel) na osi, z czystym korytarzem.
- Górne tory (3 rollovery) i 2–3 odbijacze pod nimi; odbijacze wyrzucają
  kulkę w dół, do flipperów, nie w ślepy kąt.
- Ściany, prowadnice, tory i kształt stołu są dowolne — wolno dodawać i
  przestawiać. **Jedyny stały wymóg układu:** Schody naprzemiennie — Parter po
  lewej, piętra parzyste po prawej, nieparzyste (od 3) po lewej (`gra.md`).
- **Schody to nie teleport (właściciel).** To przerwa w górnej krawędzi stołu
  po stronie Schodów — kulka fizycznie wyjeżdża przez nią w górę na następne
  piętro. Na początku przerwa jest zamknięta (krawędź ciągła), otwiera się, gdy
  warunek Schodów z `gra.md` jest spełniony. Żadnych dziurek ani pokoików
  Schodów w środku stołu.
- Wolno użyć **dowolnego** elementu, także takiego, którego jeszcze nie ma w
  kodzie (polecenie właściciela) — zaimplementuje się później. Oznacz go
  „[nowy komponent]” i opisz zachowanie w 1–2 zdaniach.

## Telefon (wymóg właściciela)

Stół musi pasować na telefon w pionie: całe piętro w jednym ekranie
440×1020 (proporcje ~9:20), bez przewijania. Elementy i symbole czytelne na
małym ekranie (nie drobnica), kciuki zasłaniają dolne rogi — tam nic do
czytania. Szkic oglądać w skali telefonu (pomniejszony do ~400 px szer.).

## Zasady dobrej gry (z prawdziwych stołów)

1. **Gracz zawsze wie, co robić** (Roger Sharpe). Migają tylko strzały, które
   są teraz celem. Reszta świateł spokojna. Za dużo migania = chaos.
2. **Każdy strzał ma nazwę, strzałkę-wkładkę przed sobą i cel.** 5–7 strzałów
   na piętro (Parter: 4–5, uczy gry). Strzałka leży na linii strzału, między
   flipperem a celem.
3. **Każdy cel trafialny z co najmniej jednego flippera po czystej linii.** Nic
   nie stoi na drodze. Najlepiej: cele lewej strony z prawego flippera i
   odwrotnie (strzały po przekątnej).
4. **Przepływ.** Po każdym strzale kulka wraca do flipperów przewidywalnie
   (orbita → inlane, dziurka → wyrzut na flipper). Brak martwych stref, gdzie
   kulka się toczy bez celu. Brak celów schowanych za innymi elementami.
5. **Misja = „zapal → zbierz”.** Kilka trafień w grupę celów zapala strzał
   zbierający (np. 3× skrzynia → miga strzałka przy lampie → strzał w lampę =
   nagroda). Postęp widoczny na symbolu (kropki/litery).
6. **Rytm nagród (dopamina).**
   - co kilka sekund: drobny odzew (odbijacz, spinner, litera, dźwięk);
   - co ~30 s: krok misji — błysk symbolu, tekst DMD, pokaz świateł;
   - raz na piętro: wielka chwila — zapalenie światła piętra, cała sala jaśnieje;
   - smaczki: skill shot przy wyrzucie, combo (orbita→orbita w 3 s),
     „hurry-up” (nagroda maleje z czasem), krótka ochrona kulki na starcie.
7. **Bez podpisów na stole (właściciel).** Gracz nie dostaje napisów „lampa”,
   „skrzynia” — symbol sam musi mówić, czym jest (rysunek lampy, skrzyni,
   beczki). Szkic rysuje stół tak, jak zobaczy go gracz; nazwy tylko w
   legendzie obok stołu. Podpisy traktują gracza jak głupca.
8. **Czytelność w 5 sekund.** Symbole się nie nakładają. Jedna grupa celów =
   jeden symbol. Maks. 4 duże symbole na piętro. Strzałki nie są losowe —
   każda wskazuje strzał.
9. **Proporcje między symbolami (właściciel).** Nie realistycznie, ale
   wiarygodnie względem siebie: drzwi najwyższe, skrzynia większa od beczki,
   lampa mniej więcej jak skrzynia. Grupy celów nie stoją w jednej poziomej
   linii z innymi symbolami — rozkładaj je na różnych wysokościach stołu.

## Szkic — co musi zawierać

- Narzędzie: `python3 tmp/sketch.py` (lub własny skrypt w `tmp/`), wymiary i
  współrzędne zgodne z grą (pole 440 szer.; flippery jak w `Floor01GroundFloor.qml`).
- Ściany, orbity, tory, wszystkie elementy z podpisami.
- Linie strzałów przerywane, kolor wg flippera (lewy/prawy).
- Strzałki-wkładki i symbole misji w docelowych miejscach.
- Legenda.

## Projekt piętra `doc/latarnik/projekt/fNN.md` — sekcje

1. **Fabuła** (z `gra.md`, bez zmian).
2. **Strzały** — tabela: nazwa, z którego flippera, co robi, dokąd wraca kulka.
3. **Misje** — kroki „zapal → zbierz”, co pokazuje symbol na każdym etapie.
4. **Odzew** — tabela: zdarzenie → światło, dźwięk, tekst DMD, punkty.
5. **Smaczki** — skill shot, combo, hurry-up.
6. **Zmiany w stosunku do `gra.md`** — tylko kształt elementów; przedmioty,
   flagi i warunki Schodów bez zmian.

## Lista kontrolna weryfikatora (każdy punkt PASS/FAIL + uzasadnienie)

1. Test 5 sekund: czy po samym szkicu widać, co jest czym i co trafić najpierw?
2. Każdy strzał ma czystą linię z flippera (nic nie przecina linii, korytarz
   ≥ 2 średnice kulki).
3. Żadne symbole/elementy się nie nakładają.
4. Każda strzałka leży na linii strzału i wskazuje cel.
5. Przepływ: dokąd wraca kulka po każdym strzale — brak martwych stref.
6. Odbijacze nie zamykają kulki w kącie, mają wyjście w stronę flipperów.
7. Misje zgodne z „zapal → zbierz”, postęp widoczny.
8. Rytm nagród: drobne / średnie / wielka chwila — wszystkie obecne.
9. Liczba strzałów i dużych symboli w limicie.
10. Fabuła, przedmioty, flagi i warunek Schodów zgodne z `gra.md`.
11. Szew flipper–prowadnica inlane: kąt prowadnicy = kąt flippera w spoczynku,
    bez szczeliny i stopnia.
