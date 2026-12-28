### Lantern

NIE IDZIEMY NA SKRÓTY! ROBIMY WSZYSTKO PORZĄDNIE JAK PRZY PRAWDZIWYM DEVELOPMENCIE GRY.

**Zasady dla wszystkich punktów**

- **Dokumentacja:** cała dokumentacja projektu (`doc/`) jest pomocna, ale niewiążąca. Jeśli uznasz coś w niej za bezsensowne, zmień to: w grze i w dokumencie.
- **Priorytet:** gdy ten plik i dokumentacja się różnią, wygrywa ten plik. Jeśli jednak dokumentacja ma lepsze rozwiązanie (np. poparte pomiarem), weź je, popraw ten plik i zapisz powód w `doc/latarnik/decyzje.md`. Nie wolno w ten sposób obniżać kryteriów „Gotowe, gdy”, żeby łatwiej zaliczyć punkt.
- **Samodzielność:** nie czekaj na właściciela. Przy wątpliwości wybierz rozwiązanie najbliższe celowi, zapisz decyzję z powodem w `doc/latarnik/decyzje.md` i idź dalej. Zatrzymaj się tylko przed czymś nieodwracalnym albo wychodzącym poza granice punktu.

0. Rozbudowa bota testowego []

   **Cel:** bot gra jak człowiek o zadanym poziomie i pokazuje, co dzieje się na stole, żeby fizykę i trudność oceniać z danych, nie na oko. Najważniejsza jest wiarygodna gra, dopiero potem obrazki: przez za słabego bota gra wyjdzie za łatwa dla ludzi.

   **Punkt wyjścia:** `src/qml/tools/GameBot.qml` gra już w całą grę, ma 3 poziomy, celowanie, łapanie kulki, raport i zapis toru. `src/qml/tools/PlayBot.qml` rysuje mapę ciepła, a `scripts/review/` obrazek ścieżki. Opis: `doc/latarnik/playtest.md`. Rozbuduj to, nie pisz od nowa.

   **Granice:** bot steruje tylko tym, co gracz (łapki, wyrzutnia), i nie zmienia fizyki ani zasad. Nie trafia do wersji dla graczy.

   **Gotowe, gdy:**
   - 3 poziomy (słaby, średni, dobry) różnią się czasem reakcji, celnością i planowaniem strzałów, a nie ułatwieniami w grze
   - w 100 grach lepszy poziom wyraźnie wygrywa ze słabszym
   - średni i dobry celują w bieżący cel piętra i łapią kulkę na łapce
   - bot sam przechodzi piętra, a dobry potrafi ukończyć grę; jeśli blokuje go układ stołu, a nie jego gra, opisz to i sprawdź ten warunek ponownie po punkcie 2
   - przejrzane są straty 30 kulek na każdym poziomie i opisane, ile z nich to wina bota, a ile stołu; oczywiste błędy bota (brak reakcji, machanie bez sensu) są usunięte
   - 100 gier liczy się bez okna, szybciej niż na żywo, z tym samym krokiem fizyki
   - to samo ziarno losowe daje tę samą grę (dziś tak nie jest)
   - po serii zapisuje jeden raport: czas kulki, miejsca strat, przejścia pięter, prędkości, zacięcia, trafienia w każdy element
   - dla każdego piętra zapisuje obrazki na tle stołu:
     - ścieżka kulki, pocięta na kolejne obrazki po ok. 10 s gry:
       - strzałki pokazują kierunek lotu
       - znaczniki czasu wzdłuż linii (0.0, 1.0, 2.0…), na tyle rzadko, żeby się nie nakładały i dały się odczytać
       - kolor = prędkość (niebieski wolno, czerwony szybko)
       - zaznaczony start odcinka i miejsce straty kulki
     - mapa ciepła ze 100 gier: im mocniejszy kolor, tym częściej piłka tam bywa
   - ścieżki powstają dla wybranych kulek: najkrótszej, typowej, najdłuższej i każdej, w której był błąd (dziwny kierunek, zacięcie, przeniknięcie)
   - świeży agent, który nie pisał tych zmian, sprawdził każde kryterium i dołączył dowód; niespełnione kryterium = punkt wraca do poprawy

1. Fizyka piłki []

   **Cel:** gra działa jak prawdziwy flipper, a gracz czuje stół: piłka ma ciężar, a strzał zależy od jego wyczucia czasu, nie od przypadku. Chodzi o to, jak porusza się piłka.

   **Punkt wyjścia:** fizyka jest już dostrojona do prawdziwego flippera i zmierzona (`doc/latarnik/fizyka.md`, `src/qml/tools/PhysicsCheck.qml`). Najpierw sprawdź obecny stan, potem popraw to, co nie spełnia kryteriów. Nie strój od nowa tego, co działa.

   **Granice:** bez wibracji i dźwięków (to punkt 4). Nie zmieniaj układu pięter (to punkt 2). Fizyka przez mechanizmy Box2D, nie własne wzory.

   **Gotowe, gdy:**
   - piłkę da się zatrzymać na uniesionej łapce i z niej wycelować
   - wcześniejszy i późniejszy strzał wyraźnie zmieniają kierunek
   - ten sam strzał trafia w ten sam cel min. 8 na 10 razy
   - w 100 grach bota piłka nie przenika przez elementy i się nie klinuje
   - błąd „piłka przy dużej prędkości leci w dziwnym kierunku” nie wraca: limit prędkości, który psuł kąt strzału, podniesiono w commicie 957f964; potwierdź to testem i sprawdź, czy ten sam objaw nie ma innej przyczyny
   - zmierzona prędkość piłki w 100 grach bota mieści się w ustalonym zakresie; limit prędkości włącza się najwyżej wyjątkowo
   - mocny strzał z łapki dolatuje na górę stołu w ok. 0,4-0,7 s
   - piłka puszczona z góry bez przeszkód stacza się do łapek w ok. 1,4 s (tyle, co na prawdziwym stole o nachyleniu 7°)
   - po każdym odbiciu kierunek zgadza się z kątem uderzenia i ruchem elementu, a piłka nie przyspiesza bez powodu (łapka, bumper, sprężyna)
   - świeży agent, który nie pisał tych zmian, sprawdził każde kryterium na działającej grze i dołączył dowód (pomiar, log albo nagranie); niespełnione kryterium = punkt wraca do poprawy

2. Gameplay i poziom trudności []

   **Cel:** gra jest atrakcyjna: gracz zawsze wie, w co celuje, przegrywa z własnej winy i chce zagrać jeszcze raz. Nie jest ani za trudna, ani za łatwa.

   **Punkt wyjścia:** każda gra zaczyna się od zera, z 3 kulkami, i ma 10 pięter do przejścia za jednym podejściem. Kulka spadająca między łapkami trafia piętro niżej, a przepada dopiero na parterze. Najpierw zmierz botem obecny stan i zapisz go jako punkt odniesienia.

   **Granice:** bez rewolucji, dostosuj to, co już jest, głównie ustawieniem elementów. Bez nowych pięter, dodatkowych żyć i pomocy. Bez wibracji, dźwięków i muzyki (to punkt 4).

   **Gotowe, gdy:**
   - każdy element potrzebny do przejścia piętra da się trafić celowym strzałem z łapki
   - najwyżej 2 na 10 strat (spadek piętro niżej albo utrata kulki) dzieje się bez szansy na reakcję
   - żaden pojedynczy strzał powtarzany w kółko nie jest najlepszą taktyką
   - kolejne piętra są stopniowo trudniejsze; żadne nie zatrzymuje bota dużo dłużej niż sąsiednie
   - sprawdzone jest, czy działa opisany w `doc/latarnik/gra.md` przelot przez ukończone piętra; jeśli nie, zdecyduj, czy go dodać, żeby po stracie kulki nie trzeba było mozolnie wracać na górę
   - wyniki ze 100 gier na każdym poziomie bota są bliskie tym celom:

     | | Słaby | Średni | Dobry |
     |---|---|---|---|
     | Przejście 1. piętra | co 2. gra | 9 na 10 gier | prawie zawsze |
     | Typowe najwyższe piętro | 2 | 4-5 | 7-8 |
     | Ukończenie gry | prawie nigdy | ok. 1 na 20 gier | ok. 1 na 4 gry |
     | Długość gry | 2-3 min | 6-8 min | 12-15 min |

   - świeży agent, który nie pisał tych zmian, sprawdził każde kryterium na działającej grze i dołączył dowód (pomiar, log albo nagranie); niespełnione kryterium = punkt wraca do poprawy

   Liczby w tabeli to założenia, nie pomiary na ludziach. Jeśli dane pokażą, że bez rewolucji są nierealne, zmień je i zapisz powód w `doc/latarnik/decyzje.md`. To jedyny wyjątek od zakazu obniżania kryteriów.

3. Historia []

   **Cel:** historia ma sens, pasuje do gry i dociera do gracza, który patrzy głównie na kulkę.

   **Punkt wyjścia:** fabuła jest opisana w `doc/latarnik/gra.md`, a teksty są w `src/story/`. Chory latarnik zszedł do wioski, gracz przejmuje wachtę, zapala światła na kolejnych piętrach i na górze ratuje statek.

   **Granice:** nie zmieniaj głównej fabuły. Teksty i niespójności poprawiaj sam. Teksty nie zatrzymują gry. Układ pięter to punkt 2, dźwięki to punkt 4.

   **Gotowe, gdy:**
   - każde piętro ma sens także dla kogoś, kto dojdzie tylko do niego: wiadomo, gdzie jest, co ma zrobić i po co
   - już na 1. piętrze gracz dowiaduje się, kim jest i dlaczego idzie na górę
   - to, co gracz robi na stole, zgadza się z tekstem; żaden tekst nie mówi o czymś, czego w grze nie ma
   - najważniejsze teksty są krótkie i pojawiają się, gdy kulka jest spokojna (np. w dziurce)
   - nie ma sprzeczności, powtórzeń ani urwanych wątków między piętrami i w zakończeniu
   - zmienione teksty są poprawione we wszystkich językach gry
   - świeży agent, który nie zna historii, obejrzał nagranie gry i na tej podstawie opowiedział fabułę; to, czego nie zrozumiał albo nie zdążył przeczytać, wraca do poprawy

4. Wibracje, dźwięki, muzyka []

   **Cel:** dźwięk i wibracje wzmacniają to, co dzieje się na stole, i nie męczą po dłuższej grze.

   **Granice:** muzyka zostaje bez zmian, wolno tylko wyrównać jej głośność. Nie zmieniaj fizyki, układu pięter ani fabuły (punkty 1-3). Używaj tylko dźwięków własnych albo z licencją pozwalającą na wydanie w Google Play; źródło i licencję zapisz.

   **Gotowe, gdy:**
   - każde ważne zdarzenie (łapka, odbicie, trafiony cel, światło, schody, strata kulki) ma własny, rozpoznawalny dźwięk
   - mocne uderzenie brzmi głośniej niż lekkie, a często powtarzany dźwięk ma kilka wariantów
   - głośność dźwięków jest wyrównana, nic nie trzeszczy, a muzyka nie zagłusza gry
   - dźwięk i wibracja przychodzą bez zauważalnego opóźnienia; opóźnienie jest zmierzone
   - wibracje są tylko przy ważnych zdarzeniach, nie przy każdym odbiciu
   - dźwięki, muzykę i wibracje da się osobno wyłączyć, a gra pamięta ten wybór
   - świeży agent, który nie pisał tych zmian, sprawdził każde kryterium i dołączył dowód (pomiar, log albo nagranie); niespełnione kryterium = punkt wraca do poprawy

   Agent nie słyszy i nie czuje telefonu. W `doc/latarnik/decyzje.md` zapisz listę rzeczy, które musi ocenić człowiek (brzmienie, siła wibracji), zamiast uznawać je za sprawdzone.