# Audyt grywalności i fabuły, piętra 1-10

Stan: 2026-10-18, drzewo robocze w trakcie refaktoru FloorFrame (opus-beacon). Zrzuty: `tmp/tide/shots/fNN-{dark,lit}.png`. Bot: PlayBot oryginalny (wejście z włazu, `tmp/tide/bot`) i łatana kopia `tmp/tide/PlayBotT.qml` z wejściem torem schodów (`entry=lane`, `tmp/tide/botl`, skill good, 20 gier na piętro).

Zastrzeżenie: bot flipuje rzadko (3-9 razy na grę), więc liczby trafień zaniżają wynik człowieka. Względne różnice między piętrami i drenaże bez kontaktu z czymkolwiek to fizyka stołu, nie słabość bota.

## Priorytety

1. **Kulka z włazu spada środkiem prosto do drenażu.** Zrzut w GameFlow: x losowe ±20, y=410, v=(0,-150). Na piętrach 2, 3, 5, 6, 7 i 10 tor pod włazem jest pusty. Bot traci tam 3 kulki w ~6 s, bez ani jednego trafienia i bez flipa. Szczelina między czubkami flipperów ma ~53 px, czyli ~2,2 średnicy kulki. Spadek kaskaduje więc przez kilka pięter, a nie przez jedno, jak zakłada gra.md. Propozycja: środkowy słupek albo odbojnik pod włazem (na każdym piętrze w tym samym miejscu), losowy boczny wektor zrzutu, ball save 5-8 s po zrzucie z góry i lekko zwężona szczelina.
2. **Nikt nie dochodzi do schodów.** W 200 grach bota z wejściem torem (skill good) schody były osiągnięte 0 razy. Przy wejściu z włazu udało się to tylko na f4 (2/10). Średnia gra trwa 13-48 s (cel: 180-360 s). Prawie każda kulka ginie środkiem (50-60 centralnych drenażów na 20 gier po 3 kulki).
3. **Dolne ~45% każdego piętra jest puste.** Poza flipperami, procami i inlane'ami nie ma tam nic, a wszystkie cele leżą w górnej połowie. Strzały są długie, a kulka wraca szybko i prosto w szczelinę. Dodać po 1-2 nisko położone cele, np. standup lub rollover nad procami. Dobrym miejscem na element dający kickback lub ball save jest wysokość y ≈ -250.
4. **f7: kulka z toru schodów wpada od razu w prawy tor powrotny.** W trace (3/3 kulki) wylatuje z toru wejścia, odbija się raz u góry przy x≈60-190, wpada w kanał x≈134-177 i zjeżdża prosto do flippera bez żadnego trafienia. Wynik: 0 trafień na grę w 20/20 grach. Sprawdzić `returnFloorRight`/`returnInnerRight` w nowym FloorFrame. Może to być efekt trwającego refaktoru.
5. **Cele i litery są nieczytelne.** Litery B-E-C-Z-K-A na f1 chowają się pod okrągłymi beczkami, NAFTA na f2 to wkładki 12 px, a kompas na f7 nie ma liter N/E/S/W. ShotArrow (szewrony) jest blady, wielokolorowy i porozrzucany, więc nie wiadomo, co wskazuje. Potrzebny jeden kolor „następny cel” (pulsujący, jasny), a reszta wygaszona.
6. **Pętle „3 przejazdy w 6 s” (f2 lina, f6 szpula) są dla telefonu za trudne.** Bot zalicza 0,35 i 0,2 przejazdu na grę. Zamienić na licznik bez okna czasowego (3 przejazdy łącznie, postęp na lampkach) albo wydłużyć okno do 15 s.
7. **Zbyt wiele trafień na zwykłe zadania.** f1: 6 beczek × 2 + klucz + skrzynia ×3 = 16 trafień. f3: 12 kawałków drewna z miękkich garnków. f8: 10 obrotów korby. f10: 6 trafień statku. Każdą liczbę obciąć mniej więcej o połowę i dać „Salwę” lub combo, które skraca odliczanie.

## Piętra

| piętro | czas gry bota (good, tor) | najczęstsze trafienia na grę | uwagi bota |
|---|---|---|---|
| f1 Parter | 48 s | klucz 1,3, beczki 0,45-0,7, skrzynia 0,8 | z włazu: 45 s, 29/30 kulek ginie środkiem |
| f2 Magazyn | 36 s | lampa 1,0, półki 0,3-0,8, mysz 0,85, pętla 0,35 | z włazu: ~6 s, 0 trafień |
| f3 Kuchnia | 26 s | garnki 3,0, piec 0,4, kubek 0,2, czajnik 0, kot 0 | z włazu: ~6 s |
| f4 Sypialnia | 21 s | budzik 7,25, skrzynka 0,85, zdjęcia 0,15-0,2 | z włazu: 24 s, schody 2/10 |
| f5 Radio | 33 s | gałka 4,3, telegraf 0,75-1,0, słuchawki 0 | z włazu: ~6 s |
| f6 Warsztat | 46 s | narzędzia 0,8-1,0, nożyce 1,0, szpula 0,2 | z włazu: ~6 s |
| f7 Mapy | 13 s | wszystko 0 (punkt 4) | z włazu: ~6 s |
| f8 Zegar | 17 s | korba 8,0, hamulec 0,85, wahadło 0 | z włazu: 21 s |
| f9 Galeria | 29 s | szyby 0,4-0,7, lina 0,75 | z włazu: 20 s |
| f10 Laterna | 19 s | zbiornik, knot, lampa po 1,0, statek 0 | z włazu: ~6 s |

### f1 Parter
- Co robić: dość jasne (skrzynia, potem zapałki, lampa, beczki, klucz), ale beczek jest dużo i nie widać liter.
- Zasłonięte: litery B-E-C-Z-K-A są pod beczkami. Ramiona czytają się jako „BEC” i „AKZ”, czyli kolejność nie odpowiada słowu. Litery trzeba przenieść na wkładki przed beczkami albo napisać je na beczkach dużą, jasną czcionką.
- Za trudne: beczka wymaga 2 trafień (razem 12). Wystarczy jedno trafienie na literę, a „Salwa” niech zbija dwie naraz.
- Skill shot miga tylko torem 0 lub 1 (`Math.random()<0.5?0:1`), nigdy torem 2. Albo to błąd, albo trzeci tor jest zbędny.
- Bumpery są miękkie (10 pkt). Na pierwszym piętrze przydałby się jeden mocny bumper, który daje dźwięk i błysk.
- Dodać: odbojnik pod włazem (punkt 1) i niski cel nad lewą procą.

### f2 Magazyn
- Zasłonięte: NAFTA to wkładki 12 px na symbolu półki, nieczytelne na telefonie. Dać 5 dużych liter nad torami.
- Rollovery półek leżą u góry (y 408), więc zrzut z włazu daje darmową literę. To miłe, ale przypadkowe. Albo to zostawić i nazwać („Coś spadło z góry: N!”), albo przesunąć tory.
- Za trudne: pętla liny, 3 przejazdy w 6 s (punkt 6).
- Usunąć lub uprościć: dwa miękkie bumpery z mąką nic nie dają poza spowalnianiem gry.

### f3 Kuchnia
- Za dużo: 12 kawałków drewna z garnków. Proponuję 6 i licznik na DMD.
- Symbole garnków stoją obok bumperów, a nie pod nimi, więc nie wiadomo, co jest garnkiem.
- Kot i czajnik nie mają w kodzie bramki światła, a floors.json wymaga `light.3` dla kota. Trzeba to zrównać.
- Kubek na lewej ścianie (-162,205): bot trafia go 0,2 razy na grę. To trudny strzał, ale opcjonalny, więc może zostać.

### f4 Sypialnia
- Zdjęcia to 4 cele w ukośnym rzędzie u góry po lewej, bot trafia każde 0,15-0,2 razy na grę. Proponuję zrobić z nich drop targety z flagą „zebrane” albo zmniejszyć liczbę do 3.
- Budzik dostaje 7 trafień na grę. Jeśli to bumper, to dobrze, bo daje dużo akcji. Trzeba dać mu dźwięk „dzyń” i światło.
- Skrzynka (dziurka po prawej stronie środka) jest czytelna.

### f5 Radio
- Najtrudniejsza mechanika do zrozumienia: gałka podnosi wskazówkę o 20, ta opada o 1,5 co 250 ms, okno to 60-80, a falę złapaną trzeba potem trafić w słuchawki (20 s). Bot trafia gałkę 4,3 razy na grę, ale słuchawek nie trafia nigdy. Proponuję pokazać wskazówkę na samym stole (łuk z zielonym polem), a nie tylko meter na DMD, i przedłużyć falę do 30 s.
- Telegraf to 3 małe standupy w kolejności 1-2-3, dobrze zrobione. Błąd resetuje kolejność, ale nie karze.

### f6 Warsztat
- Szpula: pętla 3 przejazdów w 6 s, bot zalicza 0,2 (punkt 6).
- Imadło (gonitwa 5 lampek co 350 ms) to dobry, czytelny timing shot.
- Symbol narzędzi pokazuje tylko młotek. Trzeba dorysować obcęgi i śrubokręt albo dać trzy osobne ikony przy celach.

### f7 Mapy
- Punkt 4: kulka z wejścia omija całe piętro.
- Kompas to 4 cele na pierścieniu bez liter N/E/S/W. Podpowiedź każe iść „od południa”, ale nie widać, gdzie jest południe. Litery są konieczne.

### f8 Zegar
- Pasek ciężarków to 10 kropek, a korba (spinner) zbiera 8 trafień na grę, więc to działa. Można zostać przy 10 albo zejść do 8.
- Wahadło: 0 trafień. Sprawdzić, czy jest osiągalne i czy w ogóle jest celem.

### f9 Galeria
- Wiatr 1300 bez liny i 750 z liną. Dobrze, że lina realnie pomaga i to czuć.
- 6 szyb w 2 rzędach drop targetów jest czytelne. Bot trafia każdą 0,4-0,7 razy na grę, więc to piętro jest najbliżej celu.

### f10 Laterna
- Zbiornik, knot i lampa są zaliczane w każdej grze (to dziurki blisko wejścia). Statek między 4 słupkami: 0 trafień w 20 grach, a trzeba 6. Zmniejszyć do 3-4 trafień i poszerzyć prześwit między słupkami.

## Ogólnie

**Trudność.** Drenaż środkiem dominuje wszędzie, a outlane'y są rzadkie. Ball save i kickback istnieją, ale przy tak częstych centralnych stratach nie ratują. Kickback ładuje czajnik na f3 (saveMs 10000). Proponuję:
- środkowy słupek albo „kot na środku” (kot jako postać, która raz na piętro odbija kulkę) to tematyczne rozwiązanie centralnego drenażu
- ball save po każdym zrzucie z włazu i po wejściu na nowe piętro
- mocniejsze, krótsze proce i węższa szczelina flipperów (np. kąt spoczynku zamiast ±0,5 rad dać ±0,45)

**Dopamina.** Jest: punkty, akordy, fala światła po zapaleniu lampy, haptyka, skill shot (koło ratunkowe), Salwa, iskry, kłębek kota. Brakuje:
- momentu „jackpot” na każdym piętrze, czyli błysku całego stołu i dźwięku po ukończeniu zadania, zanim otworzą się schody
- postępu widocznego na stole: każda zebrana litera lub szyba zostaje zapalona na stałe, a pasek zadań świeci
- combo za szybkie trafienia (np. ×2 przez 5 s po pętli), co daje sens strzałom z flippera
- osobnego, wyraźnego dźwięku otwarcia schodów i strzałki do toru schodów

**Telefon.**
- Tekst i symbole na stole są za małe (wkładki 12 px, litery pod beczkami). Minimum to ~24 px przy 436 px szerokości.
- Brak jednego, stałego wskaźnika „następny cel”. Podpowiedź przychodzi dopiero po 45 s, a powinna od razu migać na stole (to zadanie dla nowego komponentu Objective).
- Zrzut „dark” z FloorShot wygląda jak „lit”, bo nakładka Darkness nie renderuje się offscreen. Trzeba to sprawdzić na urządzeniu, żeby ciemne piętro było naprawdę ciemne, a cele czytelne.
- Symbolu schodów nie ma przy torze schodów na piętrach parzystych (2, 4, 6, 8). Na nieparzystych jest u góry po lewej.

## Fabuła

Piętra 1-10 trzymają się razem: latarnik zachorował i zszedł do wioski, gracz przejmuje wachtę, zbiera przedmioty i na górze ratuje statek, a kot towarzyszy mu w drodze. Wątki, które były luźne, i co zmieniłem w `src/story/texts_pl.json`:

- **f4: zdjęcia wymyślały „Olę” i „syna”.** Tych postaci nie ma nigdzie indziej. Teraz zdjęcia pokazują kota jako kocię (spina się z f3 i epilogiem), pierwszą zimę, kuter po sztormie (zapowiedź finału) i latarnika z lampą. `f4.photos.all` mówi teraz „Całe życie przy jednym świetle.”
- **f5: intro mówiło „nadać nic się nie da”, a telegraf nadaje „Słyszę was”.** Teraz intro brzmi: „Odbiornik szumi, mikrofon milczy. Został tylko telegraf.”
- **Epilog.** GameFlow wyświetla pary `epilog.telegraph` + `f10.epilog.telegraph` oraz `epilog.photos` + `f10.epilog.photos` jedna po drugiej, więc teksty się dublowały. Teraz drugi tekst z pary dopowiada pierwszy („To ta sama załoga, której telegraf nadał: Słyszę was.” i „Dopisek: dobrze, że ktoś na nie patrzył, kiedy mnie nie było.”). Usunąłem „Widziałeś nasze zdjęcia”, bo nadawało graczowi rodzaj męski i rodzinę. Znacznik „(propozycja)” w `doc/latarnik/projekt/f10.md` można zdjąć, jeśli te teksty zostają.
- `finale.ship` i `f10.rescue` mają identyczny tekst. `finale.ship` nie jest wywoływany w kodzie po id. Jeśli to martwy wpis, usunąć go, a jeśli ma wrócić, dać mu inny tekst.
- Rodzaj gracza: „Przypięty.” zmieniłem na „Lina przypięta.” (f9).
- Podpowiedzi lamp na f6, f7, f8 i f10 mówiły „czeka na zapałki z Parteru”. Zapałki zawsze są już w ręku (`Quest.use` tylko oznacza użycie, nie zabiera przedmiotu), więc gracz szukał ich niepotrzebnie. Teraz te podpowiedzi mówią „Zapałki masz przy sobie.”
- Z podpowiedzi na piętrach parzystych (f6, f8, f10) usunąłem „z lewego/prawego flippera”, bo te piętra będą lustrzane. Na nieparzystych (f3, f7) flippery zostały. Po refaktorze trzeba je sprawdzić.
- Ujednoliciłem „Brak czym zapalić” na „Nie ma czym zapalić”, „…” na „...”, a „parterze” na „Parterze” w podpowiedzi f4.

## Narzędzia (dla następnych audytów)

- `PlayBot entry=carry` jest nieaktualny: ścieżka `stairsSide*200, 405/470` nie pasuje już do toru, więc gra trwa 4 s i nic nie trafia. Kopia z `entry=lane` (spawn w `frame.entryPoint`, v=(0,1400)) jest w `tmp/tide/make_bot.py`.
- Bot nie widzi misji (`scanFloor` szuka `memberIds`/`progress`), więc tabela misji jest pusta. Po wprowadzeniu Objective trzeba podpiąć go pod nowy komponent.
- Bot flipuje za rzadko, żeby mierzyć czas ukończenia piętra. Do strojenia trudności przydałby się tryb „flip, gdy kulka jest w strefie flippera i leci w dół”.
