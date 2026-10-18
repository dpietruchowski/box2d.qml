# Uwagi właściciela

Zbiór uwag z rozmów, do zrobienia po kolei. Uwaga nie przerywa bieżącej pracy,
chyba że właściciel napisze wprost „zrób to teraz”. Zrobione przenosimy na dół
z hashem commita.

## Do zrobienia

1. Trudność rozwiązuje geometria, a nie sztuczne ratowanie piłki. Pierwszy
   krok zrobiony: skosy nad outlane'ami (61c7648), bo outlane'y brały
   większość strat. Teraz najwięcej piłek ginie środkiem: spadają obok
   gumki na procę, a jej skos i kopnięcie kierują je w szczelinę między
   flipperami. Dłuższe flippery (88 zamiast 84) nie pomogły i psuły strzały
   na szpulę (6. piętro), więc zostały cofnięte. Proca i kieszeń pod
   podniesionym flipperem (żeby dało się złapać piłkę) — sonnet-sedge.
   Trudność pięter 1–10 bot mierzy osobno (haiku-wren).
2. Bot gra jak człowiek: widzi piłkę, macha flipperami i celuje. Każdy tor
   piłki jest zapisany. Na podstawie analizy torów przestawiamy elementy tak,
   żeby gra była jak najprzyjemniejsza. Myślimy jak projektant gry, bez
   leczenia objawów. Wyższe piętra mogą być trudniejsze, ale bez przesady.
   Ktoś osobno ocenia przyjemność z gry: rytm nagród, straty
   niesprawiedliwe i zasłużone, kontrola, różnorodność.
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
8. Na koniec: stół wypełnia cały ekran każdego telefonu (stół i wyświetlacz),
   bez pasków i bez kamery jadącej za piłką. Proporcje mogą się trochę różnić,
   wtedy zmieniają się odległości między elementami i ścianami. Przeanalizować
   wpływ na grę (trudność, strzały, LayoutCheck, nagrania).
9. W innych pinballach na Androida coś zasłania drogę piłki spadającej na
   flippery — do wyjaśnienia z właścicielem, co dokładnie i czy u nas też.
10. Outlane'y są zbyt odsłonięte: wystarczy odbicie od ściany obok i piłka
   przepada. W prawdziwych stołach wejście do outlane'u jest bardziej ukryte
   (wąskie wejście, słupek między inlane'em a outlane'em, gumka nad nim).
   Zmniejszyć szansę wpadnięcia geometrią, po zmianie fizyki piłki.
11. Flipper nie jest prostokątem: prawdziwy ma grubą, okrągłą nasadę, zwęża się
   ku zaokrąglonemu czubkowi i jest otoczony gumką. Zrobić taki kształt
   (wygląd i kształt fizyczny), razem z fizyką piłki — opus-tide.

## Zrobione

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
