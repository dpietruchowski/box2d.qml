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
   piłki, Opus łączy), ocena właścicielki waży najwięcej. Proces ma posłużyć
   też następnej grze: doc/proces-testowania.md.
4. Pierwsze piętro zrobić porządnie, tak żeby było widać postęp.
5. Skróty deweloperskie do testów są w porządku (skok na piętro itd.).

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
