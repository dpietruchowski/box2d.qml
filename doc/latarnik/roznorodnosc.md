# Różnorodność elementów

Uwaga właściciela z 2026-10-19: za dużo się powtarza, gracz nie może myśleć
„o, znowu to samo”. Przy dziesięciu piętrach nie da się mieć wszystkiego
innego, więc nie robimy tego na siłę, ale staramy się.

## Co się dziś powtarza

| Mechanika | Piętra | Jak odbiera to gracz |
|---|---|---|
| Lampa: trafić tabliczkę albo dziurkę, mając zapałki | 1, 2, 4, 5, 6, 7, 8, 9 | dziewięć razy „znajdź lampę i w nią trafiaj” |
| Dziurka z celem | 1, 3 (×3), 4 (×2), 5, 6, 7 (×2), 8, 9, 10 (×3) | 16 dziurek, każda działa tak samo |
| Odbijacze „dla klimatu” | każde piętro | to samo pod innym kolorem |
| Pętla, 3 przejazdy | 2 (liny), 6 (szpula) | identyczny strzał dwa razy |
| Pasek nabijany trafieniami | 3 (garnki 12), 5 (gałka), 8 (korba 10) | trzy razy „bij, aż się napełni” |
| Zbijane tabliczki w rzędzie | 1 (beczki), 6 (narzędzia), 9 (szyby) | trzy razy rząd do zbicia |

W zestawie leżą elementy, których nie ma na żadnym piętrze: rampa
(`CurvedRamp`, a szyna powrotu schodów pokazuje, że rampa nad stołem
działa), bramka (`Gate`), bank opadających tarcz (`TargetBank`),
sekwencja tarcz (`SequenceTargets`), strzał umiejętności (`SkillShot`).

## Zasada

1. Każde piętro ma jedną mechanikę-wizytówkę, której nie ma nigdzie indziej.
2. Lampa zostaje celem każdego piętra (to historia gry), ale za każdym razem
   zapala się inaczej, pasującym do pokoju ruchem.
3. Ten sam typ elementu może wrócić, ale nie w tej samej roli: dziurka raz
   jest celem, raz zamkiem kulki, raz wyrzutnią na rampę.
4. Odbijacze tylko tam, gdzie pasują do pokoju; gdzie indziej zastępuje je
   coś, co reaguje inaczej (kowadło dzwoni, worek z mąką się kurzy, ruchomy
   cel).

## Propozycja na piętra

| Piętro | Wizytówka | Lampa zapala się… | Co znika albo się zmienia |
|---|---|---|---|
| 1 Parter | beczki do rozbicia | dziurką (pierwsze piętro uczy dziurki) | bez zmian |
| 2 Magazyn | bank opadających skrzynek na półce (`TargetBank`): zbite skrzynki odsłaniają naftę | trafieniem kołyszącej się na haku lampy (`Mover` jak wahadło) w chwili, gdy przelatuje nad torem | tabliczka lampy |
| 3 Kuchnia | piec nabijany drewnem z garnków | piec jest lampą (bez zmian) | czajnik: z dziurki w kręcący się spinner-gwizdek |
| 4 Sypialnia | sekwencja fotografii (`SequenceTargets`): ramki zapalają się po kolei, trafiasz w kolejności | przejazdem torem-sznurkiem do lampki (tor z bramką jednokierunkową, „pociągnięcie za sznurek”) | dziurka lampki |
| 5 Radio | gałka strojenia i fala | pierwszą rampą w grze: przewód biegnie rampą do lampy, przejazd ją zapala | tabliczka lampy |
| 6 Warsztat | imadło z biegnącym światełkiem | z tablicy narzędzi: zbite narzędzie spada i zapala lampę (kolejność dowolna) | szpula: zamiast drugiej pętli spinner nawijający knot |
| 7 Mapy | magnes-igła kompasu | uwięzioną kulką: trafienie podciąga łańcuszek lampy | tabliczka lampy |
| 8 Zegar | zębatki zmieniające układ, wahadło | trafieniem tarczy w przerwie między obracającymi się zębatkami | — |
| 9 Galeria | wiatr i mały flipper | tylko z małego flippera (wysoki strzał na latarnię sztormową) | szyby: zamiast rzędu sześć pojedynczych celów rozsianych po stole |
| 10 Laterna | snop światła i multiball | wielką dziurką (finał) | — |

Każda zmiana wchodzi po jednym piętrze, z tymi samymi sprawdzeniami co
dotąd (LayoutCheck 880/1020, ShotTest, HatchCheck, EntryCheck, bot) i
renderem na telefon właściciela.

## Kolejność

1. Rampa jako element zestawu (`kit/Ramp`, na wzór szyny powrotu schodów) —
   opus-tide. Potrzebna na 5. piętrze, później może wrócić w innej roli.
2. Piętra 2, 4, 5 (najwięcej powtórzeń w lampach) — sonnet-sedge.
3. Piętra 6, 7, 9.
