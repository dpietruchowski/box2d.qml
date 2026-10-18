# Uwagi właściciela

Zbiór uwag z rozmów, do zrobienia po kolei. Uwaga nie przerywa bieżącej pracy,
chyba że właściciel napisze wprost „zrób to teraz”. Zrobione przenosimy na dół
z hashem commita.

## Do zrobienia

1. **W toku.** Ikony celów nie mogą być zasłaniane przez elementy
   interaktywne. Mają stać obok, w wolnym miejscu, w tym samym rozmiarze co
   teraz (zmniejszanie to obejście) i w kolorze swojego elementu, tak żeby po
   jednym spojrzeniu na planszę było widać, co do czego służy. Sprawdza to
   LayoutCheck (`FAIL symbol ... is covered by ...`). Parter zrobiony
   (cc39975), piętra 2–10 robi opus-tide.
2. Trudność rozwiązuje geometria, a nie sztuczne ratowanie piłki. Kickback
   nie ładuje się sam co 10 s, tylko jest nagrodą zapalaną strzałem.
3. Bot gra jak człowiek: widzi piłkę, macha flipperami i celuje. Każdy tor
   piłki jest zapisany. Na podstawie analizy torów przestawiamy elementy tak,
   żeby gra była jak najprzyjemniejsza. Myślimy jak projektant gry, bez
   leczenia objawów. Wyższe piętra mogą być trudniejsze, ale bez przesady.
   Ktoś osobno ocenia przyjemność z gry: rytm nagród, straty
   niesprawiedliwe i zasłużone, kontrola, różnorodność.
4. Piłka za często grzęźnie przy skrzyni na parterze (2 minuty gry,
   kilka razy). To, że stół ją potem wybija, niczego nie załatwia: nie
   powinna tam tak często trafiać. Do sprawdzenia przy przeglądzie
   geometrii parteru. Próba z płaską deską pod skrzynią zrobiła z niej półkę
   i została cofnięta. Możliwa druga przyczyna: luźny spinner nad skrzynią
   po przeładowaniu piętra (błąd tworzenia przegubów, naprawiony w 68b61bf).
   Sprawdzić jeszcze raz po tej poprawce.

## Zrobione

- Zebrane przedmioty widać na wyświetlaczu obok punktów.
- Ikony świecą w kolorze swojego elementu, kiedy są aktywne.
- Wyświetlacz pokazuje bieżący cel (fc9bf21).
