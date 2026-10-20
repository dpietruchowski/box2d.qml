# Latarnik — muzyka

Właściciel: opus-kestrel. Kod: `src/music/compose.py`, wynik: `src/music/*.ogg`.

## Nastrój

Stara latarnia w sztormową noc, ale od środka: ciepłe drewno, mosiądz, światło
nafty. Na zewnątrz morze i wiatr. Muzyka ma być kołysanką latarnika, a nie
ścieżką przygodową. Gra pod wieloma efektami (dzwoneczki, dzwony, flippery),
więc jest cicha, spokojna i wąska w paśmie: nic nie wybija się na pierwszy
plan, nic nie zaczyna się ostro.

## Główny utwór: „Nocna wachta” (`night_watch.ogg`)

| | |
|---|---|
| Tonacja | C-dur. Dzwoneczki `chime_1…8` grają gamę C-dur od C6, a `chime_chord` to akord C, więc każdy dzwoneczek pasuje do każdego taktu. |
| Metrum, tempo | 3/4, 72 BPM: kołysanka, takt trwa 2,5 s |
| Długość pętli | 48 taktów = 120,0 s, pętla bez szwu |
| Zakres | bas od ok. 65 Hz, melodia najwyżej A5 (880 Hz), filtr dolnoprzepustowy 4,2 kHz. Dzwoneczki (C6–C7, 1–2 kHz) mają pasmo nad melodią dla siebie. |
| Głośność | szczyt −12 dBFS, RMS ok. −26 dB, takty równe (−24…−30 dB RMS) |

Instrumenty (wszystko syntezowane w czystym Pythonie, bez perkusji):

- **Pianino filcowe**: łagodne arpeggio w ósemkach, krótki atak 6 ms, szybko
  gasnące wyższe alikwoty, cichy „filcowy” stuk młoteczka. Puls całego utworu.
- **Celesta**: melodia kołysanki w częściach A i A'. Prawie czysty ton, atak
  5 ms. Celowo bez nieharmonicznego alikwotu 2,76, który mają dzwoneczki
  w grze, żeby melodia nie myliła się z efektami.
- **Harmonium**: melodia w części B, oktawę niżej i dłuższymi nutami. Dwa
  głosy lekko rozstrojone (±3 centy), oddech miecha (tremolo 5 Hz).
- **Pad**: miękkie trójdźwięki w średnicy (G3–F4), atak 1,6 s, dwa głosy
  rozstrojone na lewy i prawy kanał.
- **Smyczkowy burdon**: pryma akordu, wolny atak, delikatne vibrato.
- **Morze i wiatr**: szum fal co 7,5 s i wolne podmuchy, ok. −22 dB pod
  pianinem, ledwo słyszalne.
- **Pogłos**: splot z impulsem 3 s (RT60 2,4 s, ciemniejący ogon) jak w
  drewnianym, kamiennym wnętrzu wieży.

Forma (A – B – A' – zejście):

| Takty | Część | Harmonia (po 2 takty) | Co gra |
|---|---|---|---|
| 1–16 | A | C · Am7 · Fmaj7 · G · C · Em7 · Fmaj7 · G | pianino, pad, burdon; celesta od taktu 3 |
| 17–32 | B | Am · Em · F · C · Dm7 · Am7 · F · Gsus4 | harmonium przejmuje melodię, pad pełniejszy |
| 33–44 | A' | C · Am7 · Fmaj7 · Em7 · Dm7 · G | celesta wraca z odmianą melodii |
| 45–48 | zejście | Fmaj7 · Gsus4 · G | rzednie, prowadzi z powrotem do C w takcie 1 |

Takty 46–2 (ok. 12 s) nie mają melodii. To oddech, w którym pętla się
zamyka, więc powtórka nie rzuca się w uszy.

### Jak powstaje pętla bez szwu

1. Synteza mono przy 22 050 Hz. Każda nuta, która wybrzmiewa za końcem
   taktu 48, zawija się na początek, więc sygnał „na sucho” jest okresowy.
2. Szum morza też jest okresowy: biały szum o długości okresu, filtrowany
   przez dwa okresy, z których brany jest drugi.
3. ffmpeg dostaje trzy okresy pod rząd. Robi resampling do 44,1 kHz, pogłos
   (`afir` z impulsem z `compose.py`, w którym jest też ścieżka bezpośrednia),
   filtry 70 Hz – 4,2 kHz, i wycina dokładnie środkowy okres. Ogon pogłosu
   z końca jest więc już wpleciony w początek.
4. Normalizacja do −12 dBFS, kodowanie OGG Vorbis q3, 44,1 kHz stereo.

Render trwa ok. 26 s. Polecenie: `python3 src/music/compose.py` (pliki
pośrednie w `tmp/kestrel/`).

Odtwarzanie wymaga `QMediaPlayer` (`loops = MediaPlayer.Infinite`), bo
`QSoundEffect` gra tylko WAV. Plik jest bez szwu, ale niektóre backendy Qt
Multimedia robią przy zapętleniu krótką przerwę. Jeśli będzie słyszalna na
telefonie, rozwiązania to dwa odtwarzacze z przenikaniem albo `QAudioSink`
z PCM zdekodowanym raz do pamięci.

## Propozycja: warianty dla pięter (jeszcze nie zbudowane)

Wszystkie warianty mają tę samą siatkę 120 s, tonację i harmonię. Różnią się
składem i barwą. Przy zmianie piętra drugi odtwarzacz startuje z tej samej
pozycji i oba przenikają się przez 2–3 s, więc muzyka płynie dalej, tylko
zmienia ubranie.

**Ciemno / jasno.** Najważniejsza nagroda piętra to zapalenie lampy, więc
muzyka może za nią iść. Dopóki piętro jest ciemne, gra wersja „ciemna”:
burdon, morze, rzadkie pianino, bez melodii. Zapalenie światła przenika do
pełnej wersji piętra. Jeśli trzeba wybrać jeden pomysł, to ten.

Skład rośnie z wysokością:

| Piętro | Charakter | Prowadzi melodię |
|---|---|---|
| 1 Parter | zimno, głośniejsze morze, samo pianino i burdon | — (tylko arpeggio) |
| 2 Magazyn | + pad | pianino, pojedyncze nuty |
| 3 Kuchnia | ciepło pieca: + harmonium | harmonium |
| 4 Sypialnia | kołysanka w pełni (obecny utwór) | celesta |
| 5 Pokój radiowy | melodia jak z eteru: wąskie pasmo, lekkie trzaski | celesta „przez radio” |
| 6 Warsztat | mosiężny, metaliczny kolor | dzwonek mosiężny (miękki wibrafon) |
| 7 Pokój map | wędrowny, marynarski | harmonium jak akordeon |
| 8 Pokój zegarowy | mechaniczny | pozytywka z miękkim tykaniem |
| 9 Galeria | muzyka cichnie, przejmuje wiatr i deszcz | urywki melodii |
| 10 Laterna | pełny skład, wszystkie głosy naraz | celesta + harmonium |
| Świt (epilog) | jaśniej, wolniej, bez morza | pianino solo |

Koszt: jeden wariant to ok. 1,25 MB, więc 10 pięter po dwie wersje to
ok. 25 MB w APK. Jeśli to za dużo, są dwie drogi: wariant „ciemny” wspólny
dla wszystkich pięter albo jakość q2 (ok. 0,9 MB).
