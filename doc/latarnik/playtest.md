# Playtest tools (Latarnik)

## LayoutCheck

Static layout check of one floor, run headless like ShotTest.

Run:

    env QT_QPA_PLATFORM=offscreen XDG_CONFIG_HOME=tmp/xdg QML_XHR_ALLOW_FILE_WRITE=1 LIGHTHOUSE_ROOT=src/qml/tools/LayoutCheck.qml LIGHTHOUSE_ARGS=floor=1 timeout 120 build-desktop/src/box2d_app

Output: `tmp/layout/fN.md` (report, PASS or FAIL) and `tmp/layout/fN.png` (overlay).
Exit code 0 is PASS, 1 is FAIL, 2 is a load failure.

Checks:

1. Shot lines: from several launch points on both flippers to each questId element, a 12 px ball must reach it without hitting another body. No clear line is FAIL.
2. Symbols (Decal, Insert, Mission): FAIL on overlap, on a gap smaller than half the smaller width, or on a symbol covering another group's element. Any body or wall inside a symbol's drawn box (size x symbolScale x 0.8, minus 3 px) is FAIL `covered by`, except the bodies the insert lights (`targets`). Chevrons and arrows are exempt.
3. Narrow gaps between bodies (not guide walls) below the ball diameter are WARN.
4. Stairs funnel: floor content (not the frame) keeps at least 26 px between its outline and the guide face from (-155.4,-38) to (-200,10), mirrored on even floors. Closer is FAIL `from the stairs guide face`, because a ball comes to rest in that corner at table height 1020. Polygon bodies are measured on their real outline.
5. Counts: fewer than 6 interactive elements or more than 4 major symbols (stairs not counted) is only WARN, because the approved floor designs set the counts. FAIL stays for shot lines and symbol overlap.

Overlay colours: green is a clear sightline, red marks a failing element or symbol.

## HatchCheck

Physics check of the hatch landing column of one floor at one table height. `GameFlow.dropThroughHatch` places a ball at x in -20..20, y `frame.hatchDrop.y`, falling at 150 px/s. The frame lifts that point with the table height (floor y 270 at 880, 410 at 1020), but floor content stays bottom-anchored, so the same shelf, bumper pair or post can lie in the landing column at one height and not at another.

Run:

    env QT_QPA_PLATFORM=offscreen XDG_CONFIG_HOME=tmp/xdg QML_XHR_ALLOW_FILE_WRITE=1 LIGHTHOUSE_ROOT=src/qml/tools/HatchCheck.qml LIGHTHOUSE_ARGS=floor=2,height=950 timeout 300 build-desktop/src/box2d_app

Args: `floor`, `height` (table height, 880 to 1020), `step` (drop spacing, 0.5), `offset` (0.13, keeps drops off exact symmetry points), `seconds` (6 per ball), `out`.

Output: `tmp/hatch/f<N>.md` (give `out=tmp/hatch/h950-f2.md` to keep several heights). The directory must exist. Every drop is released with the flippers down. A drop that stays below 8 px/s for 2 s above floor y -300 is FAIL when it rests within |x| 44 of the centre line (the landing column plus a ball diameter on each side); the report names the rest spot and the bodies within 2 px of the ball. A rest farther out (a corner or a side pocket) is only WARN. Exit code 0 is PASS, 1 is FAIL.

Run it for floors 1 to 9 at 880, 950 and 1020 after any change to a floor's top 150 px or to the hatch geometry. Floor 10 has no hatch above it.

Fixes: no divider, post or bumper pair whose gap is narrower than about 28 px inside |x| < 32 near the drop height; avoid flat tops and V cradles between two round bodies.

## ShotMap

Where each flipper sends the ball, from every point on the paddle. Floor
elements are frozen (`active` false), one trial per timer tick.

    env QT_QPA_PLATFORM=offscreen XDG_CONFIG_HOME=tmp/xdg QML_XHR_ALLOW_FILE_WRITE=1 LIGHTHOUSE_ROOT=src/qml/tools/ShotMap.qml LIGHTHOUSE_ARGS=floor=1 timeout 300 build-desktop/src/box2d_app

Args: `floor`, `state` (dark by default), `side=L|R`, `mode=dead|roll|fall`,
`out` (directory, default `tmp/shotmap`, must exist), `draw` (path samples
drawn per shot, default 30).

Modes, for f from 0.15 to 0.95 of the paddle length:
- dead: ball at rest on the lowered flipper at f, flip at once;
- roll: ball rolling down the paddle from 0.12 at 260 px/s, flip when it reaches f (a feed from the inlane);
- fall: ball dropping on the paddle at f at 420 px/s, flip just before contact.

Output: `fN.md` (table per shot: launch angle, peak height, goal hits,
contacts, outcome; goal reach per element), `fN.json` (with paths) and `fN.png`
(green hit a goal, red drained, blue left, yellow right).
`python3 tmp/shot_fan.py tmp/shotmap/f1.json` prints where each shot crosses
fixed heights.

## PlayBot

Headless player for any floor `floor=N` (1–10, default 1): three balls, real flippers, skill `weak`, `average` or `good`. Floor 1 launches from the plunger lane. Other floors have no plunger, so each ball is dropped at the entry point and the entry valve carries it in.

Run one skill (20 games), floor 2 shown:

    env QT_QPA_PLATFORM=offscreen XDG_CONFIG_HOME=tmp/xdg QML_XHR_ALLOW_FILE_WRITE=1 LIGHTHOUSE_ROOT=src/qml/tools/PlayBot.qml LIGHTHOUSE_ARGS=floor=2,skill=average,games=20,seed=201 timeout 900 build-desktop/src/box2d_app

Default output directory is `tmp/playtest/lNN` (for example `tmp/playtest/l02`). Add `out=<dir>` to change it. The output folder must exist before the run: without it the report is not written, even though the log says "report written".

Output: `<out>/<skill>.md` (goal table, progress, element hits, per-game rows with item, lamp and stairs times) and `<out>/heatmap-<skill>.png` (ball positions, 20 px cells).
Exit code 0 is PASS, 1 is FAIL.

Options: `entry=top` (default) drops each ball at the top of the floor as the hatch does, `entry=lane` places it at the stairs entry with the game's entry boost (1400 px/s), which is how a ball arrives from the floor below. `balls=N` sets the balls per game (default 3). The report has a Progress table: share of games that lit the floor, collected the floor's items, opened the stairs and climbed them, and the median time to the stairs.

Limits of the bot:

- The flipper policy is one rule: flip when the ball is in a band above the flippers, with a skill-based reaction delay and miss rate. It has no aim. The band reaches 32 px above the paddle axis, because a ball rolling on the paddle sits 21–27 px above it. The ball leaves the band only past a wider margin, so a ball skimming its edge keeps one reaction and one miss roll instead of rerolling them every frame.
- The plunger lane is driven directly: the ball is held on the plate, then given a launch velocity on release. The piston alone did not reliably launch balls.
- A ball in the lane pit for 3 s is reset to the plate (a lane reset, as BallManager does), and is not counted as stuck.
- The hatch exit is not measured. Stuck and escaped balls are counted.
- Dead time is seconds with a launched ball slower than 8 px/s.
- A ball held by a kickout hole (`held`) is neither stuck nor dead. The bot plays a whole game in one synchronous loop, so holds that wait for an animation or the narrator never end by themselves; after 10 simulated seconds the bot ejects the ball and counts a long hold.
- On floor 10 lighting the lamp requests the finale; the bot ends that game there and counts it in the stairs column.
- Goals are lighting the lamp, collecting the floor's item and climbing the stairs. The `first progress` check takes the earlier of the item and the lamp.

## ShotTest

Shot-coverage check for one floor: each flipper, each angle, several kick speeds. Gravity is read from the test World (12 m/s² × 100 px/m = 1200 px/s², the same as in the game). Kick speeds default to 2000/2250/2500 px/s, which matches the flipper tip speed (motor 30 rad/s × 0.78 m ≈ 2340 px/s) at the ball contact.

Run one floor at 1° steps, for example floor 2:

    env QT_QPA_PLATFORM=offscreen XDG_CONFIG_HOME=tmp/xdg QML_XHR_ALLOW_FILE_READ=1 QML_XHR_ALLOW_FILE_WRITE=1 LIGHTHOUSE_ROOT=src/qml/tools/ShotTest.qml LIGHTHOUSE_ARGS=floor=2,state=lit,step=1 timeout 900 build-desktop/src/box2d_app

Arguments: `speeds=a/b/c` overrides the kick speeds, `out=<path>` sets the report file, `stairs=0` closes the stairs, `grant=a+b` calls `Quest.devGrant` for each name, `list=<element>` prints one `hit` line per shot that touched that element, with its shot index (use it with `trace=<index>` to follow one shot), `movers=0` freezes `Mover` bodies (they move by default; the world is stepped in a synchronous loop, so the Timer inside `Mover` never fires and ShotTest advances them itself).

`reaches=a/b/c` launches every shot from several reach points instead of one. Each value is an offset in px from the default reach, flipper length − 14, so `reaches=-4/0/4` samples the launch 4 px nearer the pivot, the default, and 4 px further out. Without the option there is one launch per angle and speed, as before; with it, the report header lists the offsets. Use it when a verdict sits near its limit: lengthening a flipper (84 → 88 px) moves every default launch by 4 px, so a verdict that flips with that depends on the launch point, not only on the floor.

Reading a FAIL row:

- A goal that is already done reads 0% in `state=lit` with the stairs open, because `devGrant("stairs.N")` grants steps such as `f9.rope`, `f5.headphones` and `f7.page` and the element deactivates. Use `stairs=0` or `state=dark`.
- A goal locked by a prerequisite reads 0% until the prerequisite exists: `f1.lamp` needs `grant=item.matches`, `f2.loop` and the `f6` tools need the floor lit (`state=lit`, `stairs=0`).
- The `stairs entry` row on odd floors counts shots, and shots that end in a hold (kettle on floor 3) stop before they can climb.

## GameBot

`speed=N` runs N world steps per frame, and game timers follow simulation time, so `speed=20` plays the same game about 6.5x faster than `speed=1`, and `speed=50` about 8.5x. Runs are not repeatable game for game, because the game start depends on wall-clock time, so compare totals over 10 or more games.

## Nagranie gry do oceny

Jedna gra prawdziwą aplikacją (`GameBot` jako korzeń okna, bot steruje tylko wejściem gracza), z której powstaje pakiet do oceny B (plansza) i C (oś czasu, tor), oraz mp4/GIF dla właścicielki.

Komenda, z katalogu repozytorium po zbudowaniu `build-desktop`:

    bash scripts/review/record.sh <run> [phone] [seed] [skill] [aim] [cradle]

- `run`: nazwa przebiegu. Wyniki idą do `tmp/review/<run>/` (katalog powstaje sam).
- `phone`: `0` (domyślnie) to okno 436x1180. `1` to okno telefonu 420x840, ale tam GameBot pada (SIGSEGV w `QPainter::drawPixmap`, renderer programowy Qt), więc do czasu naprawy używaj `0`.

- `seed`: ziarno gry, domyślnie 7. `skill`: poziom bota, domyślnie `average`.
- `aim`: `1` każe botowi celować w bieżący cel (tabela z `shotmap` albo model), domyślnie `0` (kąt losowy). `cradle`: `1` włącza łapanie kulki spadającej na uniesioną klapkę, domyślnie `0`.

Skrypt uruchamia `skill=<skill>,games=1,seed=<seed>,floor=1,speed=1,shots=0.25,trace=1,events=1,aim=<aim>,cradle=<cradle>` z pustymi ustawieniami w `tmp/review/<run>/xdg`, a potem `scripts/review/make_review.py`.

Kilka ziaren naraz: `bash scripts/review/record_many.sh <tag> <phone> <seed> <seed> ...` nagrywa po kolei `tmp/review/<tag>-s<seed>`, a na końcu `scripts/review/summary.py <tag>` pisze `tmp/review/<tag>-summary.md`: tabelę po runach (czas gry, czas życia kulek, nagrody na minutę, parter i schody, najdłuższa przerwa bez nagrody, drenaże, czujki) i mediany.

Pliki w `tmp/review/<run>/`:

- `review.mp4`: cała gra, 4 kl/s, dla właścicielki.
- `review.gif`: pierwsze 40 s, 360 px, 4 kl/s.
- `sheet.png`: 12 kadrów z podpisami (plansza dla oceny B).
- `timeline.md`: zdarzenia z czasem i pozycją oraz statystyki (czas gry, nagrody na minutę, najdłuższa przerwa bez zdarzenia i bez nagrody, drenaże wg strefy, drenaże zwrócone przez ochronę kulki).
- `path.png`: tor kulki na pierwszym kadrze. Niebieski do czerwonego to czas, zielony start, biały koniec, czerwony X drenaż, magenta pierścień utrata, żółty nagroda.
- `sentinels.md`: sześć czujek (pusty stół, teleport kulki, utknięcie, start bez launch, crash, rytm WARN). Kod wyjścia 1 przy FAIL. `make_review.py` wywołuje je na końcu.
- `events-g01.jsonl`, `trace-g01.jsonl`, `shots/`: surowe dane.
- `run.log`, `timing.txt`. Przy niezerowym kodzie wyjścia także `crash.log`, którego nic nie nadpisuje.

`t` w osi czasu i w zdarzeniach to sekundy od startu gry, ten sam zegar co `trace-g01.jsonl`.

Ścieżka na `path.png` zakłada geometrię `FloorStage` (stała `WORLD_CENTER` w `scripts/review/make_review.py`). Po zmianie tej geometrii stałą trzeba zaktualizować.
