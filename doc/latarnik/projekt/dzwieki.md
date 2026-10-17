# Dźwięki — aliasy nazw

`GameSound` (`src/src/gamesound.cpp`) przyjmuje nazwy dźwięków z dokumentów piętr i tłumaczy je na zarejestrowane dźwięki przez tabelę aliasów `aliases` w anonimowej przestrzeni nazw: `hit`→`bump`, `chime`→`chime_up`, `planks_fall`→`thud`, `radio_hiss`→`radio_static`, `siren`→`ship_horn`, `pane_wipe`→`glass_wipe`, `wind`→`wind_gust`, `gear_tick`→`tick`, `gear_grind`→`gear_clank`, `bell_bong`→`bong`. `find()` rozwiązuje alias przed szukaniem w rejestrze, więc `has()` i `play()` działają tak samo dla nazwy z dokumentu i dla nazwy zarejestrowanej. Nazwa bez aliasu trafia do rejestru wprost, a nowy dźwięk z dokumentu dopisuje się do tabeli, nie do kodu gry.

## Odstępstwa wspólne

- Spadek między piętrami (`GameFlow.fall`): gra się dźwięk `hit`, wibracja `hit` i tekst `fall.above`, w oknie 20 s. Mrugnięcie włazu nie jest robione (decyzja opus: FloorFrame nie ma lampki włazu).
