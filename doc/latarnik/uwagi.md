# Uwagi właściciela

Zbiór uwag z rozmów, do zrobienia po kolei. Uwaga nie przerywa bieżącej pracy,
chyba że właściciel napisze wprost „zrób to teraz”. Zrobione przenosimy na dół
z hashem commita.

## Do zrobienia

1. Trudność rozwiązuje geometria, a nie sztuczne ratowanie piłki. Pierwszy
   krok zrobiony: skosy nad outlane'ami (61c7648), bo outlane'y brały
   większość strat. Teraz najwięcej piłek ginie środkiem. Pomiar opus-tide
   (zadanie J, 2026-10-19): flippery 88 zamiast 84 (szczelina 1,4 piłki),
   gumka flippera sprężystość 0,5 zamiast 0,8, skrajne 15% ściany procy nie
   kopie. Strat na minutę 0,574 zamiast 0,735, outlane'y 7,8% zamiast 13,5%,
   piłkę z inlane'u da się złapać do 680 px/s (wcześniej do 366). Lżejsza
   łopatka flippera odrzucona (+20% strat). Wchodzi do kodu.
   Trudność pięter 1–10 bot mierzy osobno (haiku-wren).
2. Bot gra jak człowiek: widzi piłkę, macha flipperami i celuje. Każdy tor
   piłki jest zapisany. Na podstawie analizy torów przestawiamy elementy tak,
   żeby gra była jak najprzyjemniejsza. Myślimy jak projektant gry, bez
   leczenia objawów. Wyższe piętra mogą być trudniejsze, ale bez przesady.
   Ktoś osobno ocenia przyjemność z gry: rytm nagród, straty
   niesprawiedliwe i zasłużone, kontrola, różnorodność. Rytm nagród
   pięter 1–10 — sonnet-sedge (doc/latarnik/rytm-nagrod.md).
3. Testujemy to, co widzi gracz, a nie same statystyki bota. Nagranie
   prawdziwej gry od pierwszego uruchomienia, cztery niezależne oceny (czujki,
   Haiku ogląda nagranie i pisze swoją ocenę, Sonnet analizuje zdarzenia i tor
   piłki, Opus łączy), ocena właściciela waży najwięcej. Proces ma posłużyć
   też następnej grze: doc/proces-testowania.md.
4. Pierwsze piętro zrobić porządnie, tak żeby było widać postęp.
5. Skróty deweloperskie do testów są w porządku (skok na piętro itd.).
6. Sprawdzić, czy bot nie jest po prostu za słaby. Właściciel kilka razy
   zapalił lampę na parterze, a bot w nagraniach często nie. Analiza tego,
   jak bot traktuje piłki: drenaże, celowanie, łapanie — haiku-wren.
7. Fizyka piłki jak w prawdziwym automacie: stalowa kulka 27 mm, 80 g,
   stół pochylony o 6,5°. Przełożyć te parametry na Box2D (masa, grawitacja
   wzdłuż stołu, sprężystość ścian, gumek i flipperów, tarcie). Właściciel
   czuje, że piłka za bardzo się odbija, trudno ją opanować i raz mocno
   przyspiesza, a raz nie. Flippery działają zero-jedynkowo, zawsze z tą samą
   prędkością — sprawdzić, jak to jest w prawdziwym automacie, i zrobić tak samo.
   Pomiary wpisane w 59c8471; łapanie piłki — punkt 1.
9. Napisy nie zasłaniają toru piłki: „HOLD TO PULL” stoi między flipperami
   (w Space Cadet „Hold To Launch” też zasłania tor). Przenieść przy wyrzutnię
   albo na wyświetlacz, po polsku.
11. Flipper nie jest prostokątem: prawdziwy ma grubą, okrągłą nasadę, zwęża się
   ku zaokrąglonemu czubkowi i jest otoczony gumką. Zrobić taki kształt
   (wygląd i kształt fizyczny), razem z fizyką piłki — opus-tide.
13. Beczka na parterze była ładniejsza wcześniej: obrazek beczki w środku
   grupy, beczki wokół niego.
23. Używać bardziej różnorodnych elementów interaktywnych. Dziś piętra
   składają się głównie z dziur, bumperów, tarcz i rolloverów; w zestawie
   leżą nieużywane rampa, bramka, bank tarcz, sekwencja tarcz, pokrętło.
   „Za dużo się powtarza, żeby gracz nie myślał: o, znowu to samo.” Przy
   10 piętrach to trudne, nie na siłę, ale starać się. Plan:
   doc/latarnik/roznorodnosc.md.
24. Przegląd pięter ze screenami (2026-10-19, numery jak na
   tmp/beacon/levelmap/poziom_NN.png):
   - Piętro 1, 1b: symbol klucza ma stać nad rolloverem, a nie na nim.
   - Piętro 1, 1d: symbol lampy ma stać nad dołkiem, a nie wokół niego,
     i być tej samej wielkości co obrazek beczki w środku grupy 1a.
   - Piętro 1, 1c: osobna płytka obok skrzyni znika; trafia się w samą
     skrzynię (X na skrzyni jest celem). Bez pękania, bez odskakiwania
     wieka, skrzynia zostaje taka, jaka jest.
   - Wszystkie piętra, R5/R6: symbol schodów przenieść z wjazdu (R5) do
     rogu z otworem (R6) i pokazywać go dopiero wtedy, gdy schody są
     otwarte; przy zamkniętych schodach symbolu nie ma.
   - Wszystkie piętra: symbol nigdy nie nachodzi na element interaktywny.
     Stoi tylko nad nim albo pod nim (jak 1b, 1d). Wyjątek: grupa kilku
     elementów, jak beczki 1a, może mieć symbol pomiędzy nimi, byle
     jednoznacznie było widać, że do nich należy.
   - Piętro 2, 2a: symbol lampy nad lampą na haku.
   - Piętro 2, 2e: symbol mysiej nory nad ruchomym celem.
   - Piętro 2, 2b: półki z naftą są niezrozumiałe. Litery N-A i F-T-A oraz
     rysunki na pudłach (worek mąki, garnek, oliwiarka…) wyglądają losowo i
     nie wiadomo, że zbija się je po naftę. Do przeprojektowania.
   - Piętro 2, 2d: niejasne, jak działa spirala z liną i do czego służy.
25. Beczka TableProp zaakceptowana (2026-10-19), tylko większa, żeby łatwiej
   trafić (2bc0267). Lampa to inny typ elementu niż beczka: piłka do niej
   wjeżdża (wlot), a nie odbija się od niej.
26. Piętro 1 po przedmiotach (2026-10-19), dotyczy wszystkich pięter:
   - Koniec z symbolami na stole. Przedmiot sam mówi, czym jest, więc symbol
     lampy nad wlotem, symbol nad skrzynką, wskaźniki (LevelSymbol) i inne
     namalowane symbole znikają; robiły tylko bałagan.
   - Klucz po rozbiciu beczki leży jako przedmiot (SVG) w miejscu, gdzie się
     go zbiera, i znika po zebraniu; może być interaktywny. Tak samo inne
     przedmioty, które gdzieś wypadają.
   - Elementy na pozostałych piętrach trochę większe (beczka jest dobra).
   - Symbol schodów zastąpić narysowanymi schodami w SVG.
   - Bez liter na lampkach (B-E-C-Z-K-A znika): zwykłe kropki, bo napisy
     trudno tłumaczyć i tylko beczka miała swoje słowo.
   - Postęp widać na samym przedmiocie: do 3 trafień każde zmienia obrazek
     i kropek nie ma; powyżej 3 obrazek zmienia się w dużych krokach, a pod
     przedmiotem jest mały rząd kropek.
   - Wlot ma w SVG wyraźny otwór (ciemny, z jaśniejszym obrzeżem, od strony
     łapek), żeby bez symbolu było jasne, że tam trzeba trafić.
27. Ocena z perspektywy gracza (2026-10-19): każdy przedmiot ma mieć dobrą
   wielkość i od razu mówić, czym jest. Wzorem jest beczka; skrzynka mniej
   czytelna. Klucz po rozbiciu beczki był słabo widoczny: pojemnik po
   rozbiciu znika, a w jego miejscu wyskakuje duży przedmiot (beczka →
   klucz, skrzynka → zapałki). Każde piętro: czy da się je przejść
   (PlayBot) i czy stół jest atrakcyjny, w razie potrzeby przestawić.
28. Pierwsze piętra mają być łatwiejsze (2026-10-19). Właściciel utknął na
   parterze, bo nie mógł trafić w lampę: większy otwór i strefa łapania, na
   innych piętrach też trochę łatwiej. Lampa na parterze nie przypominała
   lampy, trzeba ją narysować wyraźnie (pałąk, klosz z płomieniem, podstawa
   z otworem). Elementy są miniaturowe: wszystkie większe o około 30%.
   Dywan na parterze się podoba: wypełnia pustą przestrzeń i jest przytulnie,
   każde piętro dostaje taki motyw na podłodze.
29. Zewnętrzne recenzje stołów przekazane przez właściciela (2026-10-19).
   Przyjęte: większe małe cele (gwiazdozbiór F7, kowadło F6, dźwignie F8,
   skały F10), jaśniejsze ciemne elementy, inny odcień F9 niż F8, luźniejsza
   góra F5. Ścianki mają wyglądać jak bandy: grubsze, drewno z mosiężną
   krawędzią i cieniem, słupek na każdym wolnym końcu, deski w tle
   przygaszone, srebro tylko dla torów drucianych. Odrzucone: kickback
   (brak sztucznych ratunków), przebudowa F4–F6 od zera, upraszczanie zdjęć.
   Na później: różne wejścia torów lub dodatkowy flipper na późnych piętrach.
30. Menu rozdziałów (2026-10-20): wyświetlacz LED na całą szerokość ekranu,
   dosunięty do góry bez ramek, jak w grze. Tytuł rozdziału dużą czcionką,
   numer rozdziału i rekord małą.
31. Jedno piętro, jedna mechanika danego rodzaju (2026-10-20). Na parterze
   beczka i skrzynka działają tak samo (rozbij, w środku coś jest). Beczka i
   lampa zostają, skrzynka dostaje inną mechanikę albo ustępuje innemu
   przedmiotowi. Przejrzeć resztę pięter i poprawić tak samo, gdzie trzeba.
32. PDF od projektanta (2026-10-20, tmp/beacon/design/): menu (wariant A),
   osiem wspólnych zasad dla stołów (cień pod przeszkodą, podłoga to nie
   przeszkoda, procy, ściany, rampy z drutu, strzałki, fartuch, jeden styl
   obiektów) i uwagi do każdego piętra. Właściciel: poprawić to, co słuszne.
34. Dodatkowa kulka (2026-10-22), na później, po fizyce. Czasem 3 kulki to
   za mało, ale kulki nie mogą być za łatwe. W prawdziwych automatach
   dodatkowa kulka (Extra Ball, „Shoot Again”) jest najpierw zapalana za
   osiągnięcie celu (tryb, seria strzałów, kombinacja), a potem trzeba ją
   jeszcze zebrać strzałem w zapalone miejsce. Każda następna wymaga więcej.
   Operator ustawia limit: zwykle jedna na kulkę w grze i kilka na grę, a po
   limicie nagroda zamienia się w punkty. Pomysł do oceny: zapalenie za
   ukończone piętro albo przedmiot, zebranie trudnym strzałem, rosnący próg,
   limit na grę.

## Zrobione

- Odbicie od flippera i siła proc (uwaga 36, 2026-10-23). Właściciel: kulka
  prawie nie odbija się od flippera i łatwo ją złapać; zsuwająca się z
  podniesionego flippera dziwnie podskakuje; procy i bumpery za mocne.
  Używać mechanizmów Box2D, nie własnej fizyki. Flipper oparty o
  ogranicznik albo trzymany na końcu ruchu jest ciałem kinematycznym Box2D,
  więc guma odbija dokładnie 0,5, a zsuwająca się kulka podskakuje w
  zgięciu tylko o 5–9 px. Kop proc i bumperów 1300 → 950 px/s (miękki
  850 → 620), w proporcji do wolniejszego strzału. Masa kulki zgadza się
  (80 g). Szczegóły w fizyka.md („Odbicie od flippera”).

- Kulka za szybka po zdjęciu limitu (uwaga 35). Bez sztucznego limitu:
  flipper ma prawdziwą masę względem kulki (był 100× za ciężki), siłę
  dobraną do ruchu w 20 ms i podtrzymanie EOS jak w prawdziwej cewce.
  Strzał wychodzi 1,8–2,1 m/s, tyle co zmierzone na wideo, a kulka spadająca
  na podniesiony flipper zostaje na nim. Trzymany flipper nie daje się
  zepchnąć szybkiej kulce (średnio 1,7°). W grze bota najszybsze kulki
  zwolniły o jedną trzecią, ale bot traci kulkę szybciej (26,6 → 19,4 s);
  do sprawdzenia ręcznie. Szczegóły i źródła w fizyka.md („Prawdziwe masy”).

- Celowanie flipperem jak na prawdziwym stole (uwaga 33). Limit prędkości
  kulki 1800 px/s przycinał prawie każdy strzał i w środku flippera
  zmieniał kąt nawet o 21°. Teraz limit to 4500 px/s, kąt maleje płynnie od
  nasady do końca, a pilnuje tego PhysicsCheck. Czajnik na 3. piętrze
  przesunięty, bo szybsza kulka klinowała się przy ścianie (957f964,
  szczegóły w fizyka.md).

- Otwarte schody to zwykła ciemna dziura w lewym górnym rogu: zaokrąglenie
  znika, ściana idzie prosto w górę, bez stopni i strzałek (0a639f7, b31a33f).

- Zebrane przedmioty widać na wyświetlaczu obok punktów.
- Ikony świecą w kolorze swojego elementu, kiedy są aktywne.
- Wyświetlacz pokazuje bieżący cel (fc9bf21).
- Ikony celów nie są zasłaniane przez elementy: stoją obok, w tym samym
  rozmiarze i kolorze swojego elementu. Pilnuje tego LayoutCheck
  (`covered by`). Parter cc39975, piętra 2–10 85c426d.
- Kickback nie ładuje się sam i nie świeci na starcie. Zapala go ukończony
  cel piętra (z jackpotem), tor iskier na parterze i czajnik.
- Piłka nie grzęźnie przy skrzyni. Spinner nad skrzynią już jej nie łapie
  (68b61bf). Górne końce tarcz są ostre, więc piłka z nich spada: skrzynia,
  lampy, imadło, hamulec. Rzędy tarcz na 5. i 9. piętrze leżą na jednej
  pochyłej linii, bez schodków (8aa88de).
- Proce stoją wyżej. Piłka na podniesionym flipperze stacza się do nasady
  i można ją złapać (f7d329c).
- Cały stół mieści się na jednym ekranie, kamera nie jeździ za piłką (dae505c).
- Gra nie startuje z zapamiętanym postępem: każda wachta zaczyna od pustego
  stołu, zostaje tylko rekord (6b484d8).
- Ratowanie piłki nie wygląda jak błąd: zamiast wyrzutu z dołu niewidzialną
  siłą jest widoczny bolec między flipperami, a piłka z outlane'u na parterze
  wraca do wyrzutni.
- Stół wypełnia ekran: pole 500 szerokości (d91964c), proporcja 19,5:9
  (telefon właściciela) jest minimalna, stół ma co najmniej 880 wysokości,
  dłuższe telefony dostają wyższy stół, krótsze pokazują boczne listwy
  (0ef6941). Piętra rozsunięte pod 880: a02dc59, 5d335b9, 66ef155, a0c289d.
- Wyświetlacz na całą szerokość, podzielony na sekcje: piętro, komunikat,
  kulki (5607d7a).
- Dół stołu poszerzony na całe 500, bez wcięcia po lewej, przejście inlane →
  flipper bez podskoku (2a8f250). Trafienia w schody: 18 → 108 na sesję
  ShotTest. Piłka ze schodów wraca drutem nad outlane'em na inlane
  (35e47a1, 29c4059).
- Outlane'y mniej odsłonięte: krawędź schodów i kickbacki przestawione,
  udział outlane'ów w stratach bota 34% → 16,5% (35e47a1, f36dbd6).
- Symbole celów połączone z elementami: półka, korba, lampa, zbiornik,
  knot (cdfd77a).
- Kilka proporcji ekranu sprawdzanych naraz: tmp/beacon_phones.sh (8 ekranów).
- Piłka wjeżdżająca na nowe piętro zjeżdża drutem obok toru wejścia na
  inlane i da się ją złapać fliperem; wcześniej 18 z 27 wejść spadało z
  powrotem (45de161).
- Flippery 88, miękka guma, brzegi procy nie kopią: łapanie piłki do
  680 px/s (cf679d7).
- Symbole celów leżą na swoich dziurach, klucz na tabliczce, czajnik wokół
  dziury (011db1a, d23995f).
- Zebrane przedmioty zostają na wyświetlaczu (7d512d3). Klucza i zapałek
  nie było widać: ikony 7×7 były za małe, a zużyte przygaszone. Teraz 9×9,
  wszystkie w pełni jasne, punkty też jaśniejsze (9fe5417).
- Piętro 2: zamiast paska NAFTA dwie półki z pudłami, które spadają po
  trafieniu, i lampa na wahadle (049c6f4). Nowy element: rampa (44b54aa).
- Symbol schodów niżej, przy wejściu do schodów (740449c).
