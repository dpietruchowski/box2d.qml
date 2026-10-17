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

Headless player for floor 1: three balls, real flippers, a plunger with a random pull and power, skill `weak`, `average` or `good`.

Run one skill (20 games):

    env QT_QPA_PLATFORM=offscreen XDG_CONFIG_HOME=tmp/xdg QML_XHR_ALLOW_FILE_WRITE=1 LIGHTHOUSE_ROOT=src/qml/tools/PlayBot.qml LIGHTHOUSE_ARGS=floor=1,skill=average,games=20,seed=201,out=tmp/playtest/l1 timeout 900 build-desktop/src/box2d_app

Output: `<out>/<skill>.md` (goal table, missions, element hits, per-game rows) and `<out>/heatmap-<skill>.png` (ball positions, 20 px cells).
Exit code 0 is PASS, 1 is FAIL.

Limits of the bot:

- The flipper policy is one rule: flip when the ball is in a band above the flippers, with a skill-based reaction delay and miss rate. It has no aim.
- The plunger lane is driven directly: the ball is held on the plate, then given a launch velocity on release. The piston alone did not reliably launch balls.
- A ball in the lane pit for 3 s is reset to the plate (a lane reset, as BallManager does), and is not counted as stuck.
- The hatch exit is not measured. Stuck and escaped balls are counted.
- Dead time is seconds with a launched ball slower than 8 px/s.
