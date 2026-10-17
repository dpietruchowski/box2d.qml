# Playtest tools (Latarnik)

## LayoutCheck

Static layout check of one floor, run headless like ShotTest.

Run:

    env QT_QPA_PLATFORM=offscreen XDG_CONFIG_HOME=tmp/xdg QML_XHR_ALLOW_FILE_WRITE=1 LIGHTHOUSE_ROOT=src/qml/tools/LayoutCheck.qml LIGHTHOUSE_ARGS=floor=1 timeout 120 build-desktop/src/box2d_app

Output: `tmp/layout/fN.md` (report, PASS or FAIL) and `tmp/layout/fN.png` (overlay).
Exit code 0 is PASS, 1 is FAIL, 2 is a load failure.

Checks:

1. Shot lines: from several launch points on both flippers to each questId element, a 12 px ball must reach it without hitting another body. No clear line is FAIL.
2. Symbols (Decal, Insert, Mission): FAIL on overlap, on a gap smaller than half the smaller width, or on a symbol covering another group's element.
3. Narrow gaps between bodies (not guide walls) below the ball diameter are WARN.
4. Counts: fewer than 6 interactive elements or more than 4 major symbols (stairs not counted) is only WARN, because the approved floor designs set the counts. FAIL stays for shot lines and symbol overlap.

Overlay colours: green is a clear sightline, red marks a failing element or symbol.

## PlayBot

Headless player for any floor `floor=N` (1–10, default 1): three balls, real flippers, skill `weak`, `average` or `good`. Floor 1 launches from the plunger lane. Other floors have no plunger, so each ball is dropped at the entry point and the entry valve carries it in.

Run one skill (20 games), floor 2 shown:

    env QT_QPA_PLATFORM=offscreen XDG_CONFIG_HOME=tmp/xdg QML_XHR_ALLOW_FILE_WRITE=1 LIGHTHOUSE_ROOT=src/qml/tools/PlayBot.qml LIGHTHOUSE_ARGS=floor=2,skill=average,games=20,seed=201 timeout 900 build-desktop/src/box2d_app

Default output directory is `tmp/playtest/lNN` (for example `tmp/playtest/l02`). Add `out=<dir>` to change it. The output folder must exist before the run: without it the report is not written, even though the log says "report written".

Output: `<out>/<skill>.md` (goal table, missions, element hits, per-game rows) and `<out>/heatmap-<skill>.png` (ball positions, 20 px cells).
Exit code 0 is PASS, 1 is FAIL.

Limits of the bot:

- The flipper policy is one rule: flip when the ball is in a band above the flippers, with a skill-based reaction delay and miss rate. It has no aim.
- The plunger lane is driven directly: the ball is held on the plate, then given a launch velocity on release. The piston alone did not reliably launch balls.
- A ball in the lane pit for 3 s is reset to the plate (a lane reset, as BallManager does), and is not counted as stuck.
- The hatch exit is not measured. Stuck and escaped balls are counted.
- Dead time is seconds with a launched ball slower than 8 px/s.

## ShotTest

Shot-coverage check for one floor: each flipper, each angle, several kick speeds. Gravity is read from the test World (12 m/s² × 100 px/m = 1200 px/s², the same as in the game). Kick speeds default to 2000/2250/2500 px/s, which matches the flipper tip speed (motor 30 rad/s × 0.78 m ≈ 2340 px/s) at the ball contact.

Run one floor at 1° steps, for example floor 2:

    env QT_QPA_PLATFORM=offscreen XDG_CONFIG_HOME=tmp/xdg QML_XHR_ALLOW_FILE_READ=1 QML_XHR_ALLOW_FILE_WRITE=1 LIGHTHOUSE_ROOT=src/qml/tools/ShotTest.qml LIGHTHOUSE_ARGS=floor=2,state=lit,step=1 timeout 900 build-desktop/src/box2d_app

Arguments: `speeds=a/b/c` overrides the kick speeds, `out=<path>` sets the report file, `stairs=0` closes the stairs.
