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
3. Piłka za często grzęźnie przy skrzyni na parterze (2 minuty gry,
   kilka razy). To, że stół ją potem wybija, niczego nie załatwia: nie
   powinna tam tak często trafiać. Do sprawdzenia przy przeglądzie
   geometrii parteru. Próba z płaską deską pod skrzynią zrobiła z niej półkę
   i została cofnięta. Możliwa druga przyczyna: luźny spinner nad skrzynią
   po przeładowaniu piętra (błąd tworzenia przegubów, naprawiony w 68b61bf).
   Pomiar opus-tide po tej poprawce: spinner już nie łapie piłki. Piłka
   za to balansuje na płaskim końcu tarczy skrzyni (104,−27) i stacza się
   dopiero po kilku sekundach. To samo dzieje się na tarczy lampy na 2.
   piętrze. Poprawka w samej tarczy (końce, z których piłka spada), dla
   wszystkich pięter — opus-tide.

## Zrobione

- Zebrane przedmioty widać na wyświetlaczu obok punktów.
- Ikony świecą w kolorze swojego elementu, kiedy są aktywne.
- Wyświetlacz pokazuje bieżący cel (fc9bf21).
- Ikony celów nie są zasłaniane przez elementy: stoją obok, w tym samym
  rozmiarze i kolorze swojego elementu. Pilnuje tego LayoutCheck
  (`covered by`). Parter cc39975, piętra 2–10 85c426d.
- Kickback nie ładuje się sam i nie świeci na starcie. Zapala go ukończony
  cel piętra (z jackpotem), tor iskier na parterze i czajnik.
