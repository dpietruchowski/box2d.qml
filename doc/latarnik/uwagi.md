# Uwagi właściciela

Zbiór uwag z rozmów, do zrobienia po kolei. Uwaga nie przerywa bieżącej pracy,
chyba że właściciel napisze wprost „zrób to teraz”. Zrobione przenosimy na dół
z hashem commita.

## Do zrobienia

1. Trudność rozwiązuje geometria, a nie sztuczne ratowanie piłki. Pierwszy
   krok zrobiony: skosy nad outlane'ami (61c7648), bo outlane'y brały
   większość strat. Dalej: tor spod spinnera na parterze, odbicia od
   procy w środek, piętra 2 i 4 (sonda ścian haiku-wren).
2. Bot gra jak człowiek: widzi piłkę, macha flipperami i celuje. Każdy tor
   piłki jest zapisany. Na podstawie analizy torów przestawiamy elementy tak,
   żeby gra była jak najprzyjemniejsza. Myślimy jak projektant gry, bez
   leczenia objawów. Wyższe piętra mogą być trudniejsze, ale bez przesady.
   Ktoś osobno ocenia przyjemność z gry: rytm nagród, straty
   niesprawiedliwe i zasłużone, kontrola, różnorodność.
3. Piłka za często grzęźnie przy skrzyni na parterze (2 minuty gry,
   kilka razy). To, że stół ją potem wybija, niczego nie załatwia: nie
   powinna tam tak często trafiać. Do sprawdzenia przy przeglądzie
   geometrii parteru. Próba z płaską deską pod skrzynią zrobiła z niej półkę
   i została cofnięta. Możliwa druga przyczyna: luźny spinner nad skrzynią
   po przeładowaniu piętra (błąd tworzenia przegubów, naprawiony w 68b61bf).
   Pomiar po tej poprawce robi opus-tide.

## Zrobione

- Zebrane przedmioty widać na wyświetlaczu obok punktów.
- Ikony świecą w kolorze swojego elementu, kiedy są aktywne.
- Wyświetlacz pokazuje bieżący cel (fc9bf21).
- Ikony celów nie są zasłaniane przez elementy: stoją obok, w tym samym
  rozmiarze i kolorze swojego elementu. Pilnuje tego LayoutCheck
  (`covered by`). Parter cc39975, piętra 2–10 85c426d.
- Kickback nie ładuje się sam i nie świeci na starcie. Zapala go ukończony
  cel piętra (z jackpotem), tor iskier na parterze i czajnik.
