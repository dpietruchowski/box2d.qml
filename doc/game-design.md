# Game Design: Climbing Pinball with a Story

This document is outdated and is replaced by `doc/latarnik/gra.md`.

Status: idea, not implemented. This file records the direction so it is not lost.

## Core idea

The table is one tall board and the goal is to push the ball **upward**, level
after level, until the top is reached. The game is finished when the player
gets there; the credits roll at the end.

Two changes against the current game:

1. **More levels.** Today there are three sections (`SectionClassic`,
   `SectionIce`, `SectionFire`). The climb needs many more, each with its own
   look and its own obstacles.
2. **No safety net.** Today a ball lost in an upper section just falls into the
   section below and only a drain in the bottom section costs a ball
   (see the header of `PinballGame.qml`). In the new design the player is **not
   protected from falling**: a fall loses height. Climbing is the point, so
   falling has to hurt.

## Story

A pinball museum guide's advice was that the story is the most important part
of a pinball game. So the game gets a plot that can be **finished**, and the
ending is followed by **credits**.

Rough shape (to be written):

- an opening scene that explains why the ball climbs,
- a short story beat on reaching each level or group of levels,
- a final level and an ending scene,
- credits after the ending.

The story text itself is not written yet.

## Decisions

- **A fall costs a ball, exactly as today.** Nothing protects the ball from
  falling; only skilled flipper play does.
- **No checkpoints.**
- **10 levels.**
- **No saved progress.** A run is played from the start every time.
- **Balls:** three, as today. How they interact with the climb is not decided.
- **Camera:** following the ball, as it works now, stays.

## Open questions

- **Story setting and tone.** Not decided: who the ball is, what is at the top,
  humorous or serious.
- **How the story is told.** Text screens between levels, messages in play, or
  both. The game already has a message overlay (`showMessage`).
- **Does the score still matter?** With a finishable climb, decide whether the
  multiplier and the high score stay, or reaching the top is the goal.

## What the current code already gives

- Stacked sections on one board and a camera that follows the ball upward
  (`viewSection`, `cameraY`).
- A bonus for reaching a higher section, paid once per ball (`reachedSection`).
- Per-section content as separate QML files, so new levels are new files
  registered in `src/CMakeLists.txt` and instantiated in `PinballGame.qml`.

What does not exist yet: the extra levels (seven more to reach ten), story
text, an ending, and credits.
