import argparse
import collections
import glob
import json
import math
import re
import statistics
from pathlib import Path

WALL_NAMES = {"wall", "Ball", "Plunger"}
SENSOR_NAMES = {"LowerPlayfield", "EntryLane", "StairsLane", "Rollover", "FrameGate", "Pivot", "Kickback L", "Kickback R"}
REWARD_TYPES = ("item", "lit", "stairs")
PIVOT_END = 0.3
FAIR_WINDOW = 1.5
REACH = 40.0
CATCH_SPEED = 300.0
CRADLE_SPEED = 60.0
CRADLE_TIME = 0.25
STUCK_RADIUS = 20.0
STUCK_TIME = 2.0
SAMPLE_BREAK = 0.2
LANE_X = 182.0
REWARD_MERGE = 0.25
DRY_LONG = 10.0
DRY_TARGET = 20.0
EARLY_DRAIN = 6.0
SHOT_WINDOW = 2.0
FLIPPER_NAMES = ("Flipper L", "Flipper R")
DEFAULT_FLIPPERS = [
    {"side": 1, "px": -88.0, "py": -405.0, "tipx": -18.2, "tipy": -451.8},
    {"side": -1, "px": 88.0, "py": -405.0, "tipx": 18.3, "tipy": -451.8},
]


def read_jsonl(path):
    return [json.loads(line) for line in Path(path).read_text().splitlines() if line.strip()]


def is_source(name):
    return name not in WALL_NAMES and not name.startswith("Floor") and name not in SENSOR_NAMES


def seg_param(px, py, ax, ay, bx, by):
    dx = bx - ax
    dy = by - ay
    length2 = dx * dx + dy * dy
    return 0.0 if length2 == 0 else ((px - ax) * dx + (py - ay) * dy) / length2


def seg_distance(px, py, ax, ay, bx, by):
    u = max(0.0, min(1.0, seg_param(px, py, ax, ay, bx, by)))
    return math.hypot(px - (ax + u * (bx - ax)), py - (ay + u * (by - ay)))


def path_distance(samples, seg):
    best = 1e9
    points = []
    for first, second in zip(samples, samples[1:]):
        steps = max(1, int(math.hypot(second[1] - first[1], second[2] - first[2]) / 10))
        for k in range(steps + 1):
            u = k / steps
            points.append((first[1] + (second[1] - first[1]) * u, first[2] + (second[2] - first[2]) * u))
    if len(samples) == 1:
        points.append((samples[0][1], samples[0][2]))
    for x, y in points:
        if seg_param(x, y, *seg) >= PIVOT_END:
            best = min(best, seg_distance(x, y, *seg))
    return best


def pct(values, p):
    if not values:
        return None
    ordered = sorted(values)
    return ordered[min(len(ordered) - 1, int(math.ceil(p * len(ordered))) - 1)]


def fmt(value, digits=1):
    if value is None:
        return "-"
    if isinstance(value, float):
        return ("%." + str(digits) + "f") % value
    return str(value)


def table(header, rows):
    lines = ["| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
    for row in rows:
        lines.append("| " + " | ".join(fmt(v) for v in row) + " |")
    return lines


class Game:
    def __init__(self, label, number, events_path, trace_path):
        self.label = label
        self.number = number
        self.events = [e for e in read_jsonl(events_path) if e["type"] not in ("shot", "view")]
        self.balls = collections.defaultdict(list)
        self.contacts = []
        self.presses = []
        self.drains = []
        self.goals = []
        self.catches = []
        self.flippers = DEFAULT_FLIPPERS
        for rec in read_jsonl(trace_path):
            kind = rec["k"]
            if kind == "t":
                self.balls[rec["id"]].append((rec["t"], rec["x"], rec["y"], rec["vx"], rec["vy"]))
            elif kind == "c":
                self.contacts.append(rec)
            elif kind == "f":
                self.presses.append(rec)
            elif kind == "d":
                self.drains.append(rec)
            elif kind == "h":
                self.catches.append(rec)
            elif kind == "g":
                self.goals.append(rec)
                if rec["what"] == "setup":
                    self.flippers = rec["flippers"]
        ends = [e["t"] for e in self.events if e["type"] == "end"]
        self.end = ends[-1] if ends else max([e["t"] for e in self.events] or [0.0])
        starts = [e["t"] for e in self.events if e["type"] == "start"]
        self.start = starts[0] if starts else 0.0
        self.launches = sorted(e["t"] for e in self.events if e["type"] == "launch")
        self.segments = {
            "Flipper L": self.segment(1),
            "Flipper R": self.segment(-1),
        }
        self.held = {"L": [], "R": []}
        began = {}
        for rec in self.presses:
            if rec["on"]:
                began[rec["side"]] = rec["t"]
            elif rec["side"] in began:
                self.held[rec["side"]].append((began.pop(rec["side"]), rec["t"]))
        for side, t0 in began.items():
            self.held[side].append((t0, self.end))

    def segment(self, side):
        fl = next((f for f in self.flippers if f["side"] == side), DEFAULT_FLIPPERS[0 if side == 1 else 1])
        return (fl["px"], fl["py"], fl["tipx"], fl["tipy"])

    def is_held(self, side, t):
        return any(a <= t <= b for a, b in self.held[side])

    def near_flipper(self, x, y):
        return min(seg_distance(x, y, *seg) for seg in self.segments.values())

    def goal_at(self, t):
        goal = None
        for rec in self.goals:
            if rec["what"] == "goal" and rec["t"] <= t:
                goal = rec
        return goal

    def last_launch(self, t):
        before = [x for x in self.launches if x <= t]
        return before[-1] if before else self.start

    def next_launch(self, t):
        after = [x for x in self.launches if x > t]
        return after[0] if after else None


def load_run(run):
    games = []
    for trace in sorted(glob.glob(str(Path(run) / "trace-g*.jsonl"))):
        number = int(re.search(r"trace-g(\d+)", trace).group(1))
        events = Path(run) / ("events-g%02d.jsonl" % number)
        if events.exists():
            games.append(Game(Path(run).name, number, events, trace))
    return games


def classify_drain(game, d):
    ball = game.balls.get(d["id"], [])
    life = d["t"] - game.last_launch(d["t"])
    before = [c for c in game.contacts if c["id"] == d["id"] and c["t"] <= d["t"]]
    sources = [c for c in before if is_source(c["what"]) and c["what"] not in FLIPPER_NAMES]
    source = sources[-1] if sources else None
    source_text = "-" if not source else "%s %.1f s before at (%d, %d)" % (source["what"], d["t"] - source["t"], source["x"], source["y"])
    if d["outcome"] == "saved":
        return "saved", "returned to the launcher by the ball save", source_text, life
    window = [s for s in ball if d["t"] - FAIR_WINDOW <= s[0] <= d["t"] + 0.05]
    reach = min([path_distance(window, seg) for seg in game.segments.values()]) if window else 1e9
    working = None
    for c in before:
        if c["what"] in FLIPPER_NAMES and c["t"] >= d["t"] - FAIR_WINDOW:
            if seg_param(c["x"], c["y"], *game.segments[c["what"]]) >= PIVOT_END:
                working = d["t"] - c["t"]
    touch = d.get("lastFlipperTouch")
    if working is not None:
        verdict, why = "fair", "paddle hit the ball on its working part %.1f s before" % working
    elif reach <= REACH:
        verdict, why = "fair", "path passed %d px over a paddle" % reach
    elif touch is not None and touch <= FAIR_WINDOW:
        verdict, why = "unfair", "only the pivot end touched it %.1f s before" % touch
    elif life < EARLY_DRAIN:
        verdict, why = "unfair", "no flipper chance, %.1f s after the launch" % life
    else:
        verdict, why = "unfair", "no flipper chance in the last %.1f s" % FAIR_WINDOW
    return verdict, why, source_text, life


def drain_section(games, lines, stats):
    rows = []
    counts = collections.Counter()
    zones = collections.Counter()
    lives = []
    for game in games:
        for d in game.drains:
            if d["outcome"] not in ("lost", "saved"):
                continue
            verdict, why, source, life = classify_drain(game, d)
            counts[verdict] += 1
            zones[(verdict, d["side"])] += 1
            if d["outcome"] == "lost":
                lives.append(life)
            rows.append((game.number, d["t"], d["id"], d["side"], life, verdict, why, source))
    lines.append("## Drains")
    lines.append("")
    lines.append("Fair = in the last %.1f s a paddle hit the ball on its working part (outer 70%%), or the path came within %d px of a resting paddle. Unfair = neither; a clip of the pivot end counts as unfair because the flipper cannot act there. Saved = returned to the launcher by the ball save. Life = seconds from the launch to the drain. Source = last element the ball touched, not counting the flippers, walls, lane sensors and kickbacks (where the ball came from to the drain). Rewards per ball in the rhythm table count from each launch." % (FAIR_WINDOW, REACH))
    lines.append("")
    if not rows:
        lines.append("No drains in this recording.")
        lines.append("")
    else:
        lines += table(["game", "t s", "ball", "zone", "life s", "verdict", "reason", "source"], rows)
        lines.append("")
        sides = ["L-out", "L-flip", "centre", "R-flip", "R-out"]
        lines += table(["verdict"] + sides + ["all"], [
            [v] + [zones[(v, s)] for s in sides] + [counts[v]] for v in ("fair", "unfair", "saved")
        ])
        lines.append("")
        if lives:
            lines.append("Ball life of lost balls: median %s s, shortest %s s, longest %s s (%d balls)." % (
                fmt(statistics.median(lives)), fmt(min(lives)), fmt(max(lives)), len(lives)))
            lines.append("")
    stats["fair"] = counts["fair"]
    stats["unfair"] = counts["unfair"]
    stats["saved"] = counts["saved"]
    stats["lives"] = lives
    stats["zones"] = ", ".join("%s %d" % (s, n) for s, n in collections.Counter(r[3] for r in rows if r[5] != "saved").most_common()) or "none"


def reward_times(game):
    times = sorted(e["t"] for e in game.events if e["type"] in REWARD_TYPES)
    merged = []
    for t in times:
        if not merged or t - merged[-1] > REWARD_MERGE:
            merged.append(t)
    return merged


def rhythm_section(games, lines, stats):
    lines.append("## Reward rhythm")
    lines.append("")
    lines.append("A reward is an item, lit or stairs event (events closer than %.2f s merge). Dry spell = time between rewards, counted from the game start and to the game end. Target: no dry spell of %d s or more." % (REWARD_MERGE, DRY_TARGET))
    lines.append("")
    rows = []
    long_rows = []
    longest = 0.0
    rewards_total = 0
    minutes = 0.0
    for game in games:
        rewards = reward_times(game)
        marks = [0.0] + rewards + [game.end]
        gaps = [b - a for a, b in zip(marks, marks[1:])]
        longest = max(longest, max(gaps))
        rewards_total += len(rewards)
        minutes += game.end / 60.0
        bounds = game.launches + [game.end + 1e-6]
        per_ball = [sum(1 for r in rewards if first <= r < second) for first, second in zip(bounds, bounds[1:])]
        rows.append((game.number, game.end, len(rewards), len(rewards) / (game.end / 60.0) if game.end else None,
                     statistics.median(gaps), pct(gaps, 0.9), max(gaps), " / ".join(str(n) for n in per_ball)))
        for a, b in zip(marks, marks[1:]):
            if b - a < DRY_LONG:
                continue
            zone_count = collections.Counter()
            for samples in game.balls.values():
                for t, x, y, _, _ in samples:
                    if a <= t <= b and x < LANE_X:
                        zone_count["flipper area" if y < -330 else "lower" if y < -100 else "middle" if y < 250 else "upper"] += 1
            total = sum(zone_count.values()) or 1
            goal = game.goal_at(a)
            drains = sum(1 for d in game.drains if d["outcome"] in ("lost", "saved") and a <= d["t"] <= b)
            long_rows.append((game.number, "%.0f-%.0f" % (a, b), b - a, "OVER" if b - a >= DRY_TARGET else "", drains,
                              (goal.get("element") if goal else None) or "-",
                              ", ".join("%s %d%%" % (z, round(100 * n / total)) for z, n in zone_count.most_common())))
    lines += table(["game", "game s", "rewards", "per min", "median gap s", "p90 gap s", "longest gap s", "rewards per ball"], rows)
    lines.append("")
    if long_rows:
        lines.append("Dry spells of %d s or more (goal = the quest step open at the start of the spell; the last column is where the ball was):" % DRY_LONG)
        lines.append("")
        lines += table(["game", "t s", "length s", "vs target", "balls lost", "goal", "ball zones"], sorted(long_rows, key=lambda r: -r[2]))
        lines.append("")
    stats["rewards"] = rewards_total
    stats["per_minute"] = rewards_total / minutes if minutes else 0.0
    stats["longest_gap"] = longest


def progress_section(games, lines, stats):
    lines.append("## Floor progress")
    lines.append("")
    rows = []
    lit_times = []
    stairs_times = []
    for game in games:
        lit = [e["t"] for e in game.events if e["type"] == "lit" and e["detail"] == "f1"]
        stairs = [e["t"] for e in game.events if e["type"] == "stairs" and e["detail"] == "f1"]
        crate = max([int(e["detail"].split()[-1]) for e in game.events if e["type"] == "item" and e["detail"].startswith("f1.crate ")] or [0])
        barrels = sorted(e["detail"].split(".")[-1] for e in game.events if e["type"] == "item" and e["detail"].startswith("f1.barrels.") and not e["detail"].endswith("started"))
        balls = sum(1 for e in game.events if e["type"] == "lost")
        if lit:
            lit_times.append(lit[0])
        if stairs:
            stairs_times.append(stairs[0])
        rows.append((game.number, game.end, balls, "%d/3" % crate, " ".join(barrels) or "-", lit[0] if lit else None, stairs[0] if stairs else None,
                     "yes" if stairs else "no"))
    lines += table(["game", "game s", "balls lost", "crate", "barrels", "lamp lit s", "stairs open s", "floor done in one shift"], rows)
    lines.append("")
    stats["lit"] = len(lit_times)
    stats["games"] = len(games)
    stats["lit_times"] = lit_times


def control_section(games, lines, stats):
    total = 0
    catchable = 0
    cradles = []
    for game in games:
        for samples in game.balls.values():
            run = None
            for t, x, y, vx, vy in samples:
                if x >= LANE_X:
                    run = None
                    continue
                total += 1
                near = game.near_flipper(x, y)
                speed = math.hypot(vx, vy)
                if near <= REACH and speed < CATCH_SPEED:
                    catchable += 1
                side = None
                if near <= REACH and speed < CRADLE_SPEED:
                    for candidate in ("L", "R"):
                        if game.is_held(candidate, t):
                            side = candidate
                if side and run and t - run[2] < SAMPLE_BREAK:
                    run = (run[0], run[1], t)
                else:
                    if run and run[2] - run[1] >= CRADLE_TIME:
                        cradles.append((game.number, run[0], run[1], run[2]))
                    run = (side, t, t) if side else None
            if run and run[2] - run[1] >= CRADLE_TIME:
                cradles.append((game.number, run[0], run[1], run[2]))
    flips = 0
    hits = 0
    by_via = collections.defaultdict(lambda: [0, 0])
    for game in games:
        for press in game.presses:
            if not press["on"] or press.get("via") == "catch":
                continue
            goal = game.goal_at(press["t"])
            if not goal or not goal.get("element"):
                continue
            hit = any(c["what"] == goal["element"] and press["t"] <= c["t"] <= press["t"] + SHOT_WINDOW for c in game.contacts)
            flips += 1
            hits += hit
            via = press.get("via", "-")
            by_via[via][0] += 1
            by_via[via][1] += hit
    lines.append("## Control moments")
    lines.append("")
    seconds = total / 30.0
    lines.append("Ball time on the table (lane excluded): %.0f s. Catchable = within %d px of a resting paddle and slower than %d px/s. Cradle = ball slower than %d px/s within %d px of a paddle while that flipper is held, for at least %.2f s." % (seconds, REACH, CATCH_SPEED, CRADLE_SPEED, REACH, CRADLE_TIME))
    lines.append("")
    lines += table(["catchable s", "catchable share", "cradles", "mean cradle s", "flips at a goal", "hit the goal within %.0f s" % SHOT_WINDOW, "rate"], [[
        catchable / 30.0, "%.1f%%" % (100.0 * catchable / total if total else 0), len(cradles),
        statistics.mean(c[3] - c[2] for c in cradles) if cradles else None,
        flips, hits, "%.0f%%" % (100.0 * hits / flips) if flips else "-",
    ]])
    lines.append("")
    if cradles:
        lines += table(["game", "side", "t s", "held s"], [(c[0], c[1], c[2], c[3] - c[2]) for c in cradles[:12]])
        lines.append("")
    if len(by_via) > 1 or (by_via and "-" not in by_via):
        lines += table(["press via", "presses at a goal", "hit the goal"], [(v, n[0], n[1]) for v, n in sorted(by_via.items())])
        lines.append("")
    catch_records = [h for game in games for h in game.catches]
    if catch_records:
        settled = sum(1 for h in catch_records if h["what"] == "settled")
        attempts = sum(1 for h in catch_records if h["what"] == "catch")
        lines.append("Bot catch records: %d attempts, %d settled." % (attempts, settled))
        lines.append("")
    stats["cradles"] = len(cradles)
    stats["catchable_share"] = 100.0 * catchable / total if total else 0.0
    stats["flip_rate"] = 100.0 * hits / flips if flips else 0.0


def dead_section(games, lines, stats):
    lines.append("## Dead time")
    lines.append("")
    lines.append("Dead time = the ball is not playable: waiting for the launch (start or after a drain) plus a ball lying within %d px for %d s or more away from the flippers and the lane." % (STUCK_RADIUS, STUCK_TIME))
    lines.append("")
    rows = []
    spots = []
    dead_total = 0.0
    play_total = 0.0
    for game in games:
        waiting = 0.0
        first = game.launches[0] if game.launches else None
        if first is not None:
            waiting += max(0.0, first - game.start)
        for d in game.drains:
            if d["outcome"] not in ("lost", "saved"):
                continue
            nxt = game.next_launch(d["t"])
            if nxt is not None:
                waiting += nxt - d["t"]
        stuck = 0.0
        episodes = 0
        for samples in game.balls.values():
            anchor = None
            for t, x, y, _, _ in samples + [(1e9, 1e9, 1e9, 0, 0)]:
                if anchor and t - anchor[3] <= SAMPLE_BREAK and math.hypot(x - anchor[0], y - anchor[1]) <= STUCK_RADIUS:
                    anchor = (anchor[0], anchor[1], anchor[2], t)
                    continue
                if anchor and anchor[3] - anchor[2] >= STUCK_TIME and anchor[0] < LANE_X and game.near_flipper(anchor[0], anchor[1]) > REACH:
                    stuck += anchor[3] - anchor[2]
                    episodes += 1
                    spots.append((game.number, anchor[2], anchor[3] - anchor[2], anchor[0], anchor[1]))
                anchor = (x, y, t, t)
        dead = waiting + stuck
        dead_total += dead
        play_total += game.end
        rows.append((game.number, game.end, waiting, stuck, episodes, "%.0f%%" % (100.0 * dead / game.end) if game.end else "-"))
    lines += table(["game", "game s", "waiting for launch s", "ball lying still s", "still episodes", "dead share"], rows)
    lines.append("")
    if spots:
        lines.append("Ball lying still outside the flippers:")
        lines.append("")
        lines += table(["game", "t s", "length s", "x", "y"], spots[:12])
        lines.append("")
    stats["dead_share"] = 100.0 * dead_total / play_total if play_total else 0.0
    stats["stuck"] = len(spots)


def visits_section(games, lines):
    minutes = sum(g.end for g in games) / 60.0
    hits = collections.Counter()
    for game in games:
        for c in game.contacts:
            if is_source(c["what"]):
                hits[c["what"]] += 1
    lines.append("## Element contacts")
    lines.append("")
    lines.append("Contacts per element (walls, plunger and lane sensors left out), %.1f minutes of play:" % minutes)
    lines.append("")
    lines += table(["element", "contacts", "per min"], [(k, n, n / minutes if minutes else None) for k, n in hits.most_common(14)])
    lines.append("")


def rate_run(run):
    games = load_run(run)
    if not games:
        raise SystemExit("no trace-gNN.jsonl with events-gNN.jsonl in %s" % run)
    stats = {}
    lines = ["# Rating C: %s" % Path(run).name, "",
             "Source: events-gNN.jsonl and trace-gNN.jsonl from the recording. t = seconds from the game clock, coordinates are floor-local with y up (drain at about -516, flipper line at about -405).", ""]
    progress_section(games, lines, stats)
    drain_section(games, lines, stats)
    rhythm_section(games, lines, stats)
    control_section(games, lines, stats)
    dead_section(games, lines, stats)
    visits_section(games, lines)
    stats["time"] = sum(g.end for g in games)
    stats["name"] = Path(run).name
    (Path(run) / "rating-c.md").write_text("\n".join(lines) + "\n")
    return stats


def pooled(all_stats):
    lines = ["# Rating C pooled", "",
             "| run | game s | lamp lit | fair | unfair | saved | drains by zone | ball life median s | rewards/min | longest gap s | cradles | dead share |",
             "|---|---|---|---|---|---|---|---|---|---|---|---|"]
    lives = []
    for s in all_stats:
        lives += s["lives"]
        lines.append("| %s | %.1f | %d/%d | %d | %d | %d | %s | %s | %.2f | %.1f | %d | %.0f%% |" % (
            s["name"], s["time"], s["lit"], s["games"], s["fair"], s["unfair"], s["saved"], s["zones"],
            fmt(statistics.median(s["lives"]) if s["lives"] else None), s["per_minute"], s["longest_gap"], s["cradles"], s["dead_share"]))
    lit = sum(s["lit"] for s in all_stats)
    games = sum(s["games"] for s in all_stats)
    gaps = [s["longest_gap"] for s in all_stats]
    lines += ["",
              "Lamp lit in %d of %d games. Ball life median %s s over %d lost balls. Longest dry spell per run: median %s s, worst %s s (target under %d s). Fair drains %d, unfair %d, saved %d." % (
                  lit, games, fmt(statistics.median(lives) if lives else None), len(lives),
                  fmt(statistics.median(gaps)), fmt(max(gaps)), DRY_TARGET,
                  sum(s["fair"] for s in all_stats), sum(s["unfair"] for s in all_stats), sum(s["saved"] for s in all_stats))]
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description="Rating C for recordings in tmp/review/<run>/")
    parser.add_argument("runs", nargs="+")
    parser.add_argument("--pool", help="write the pooled table of several runs to this file")
    args = parser.parse_args()
    all_stats = []
    for run in args.runs:
        all_stats.append(rate_run(run))
        print("wrote %s" % (Path(run) / "rating-c.md"))
    if len(all_stats) > 1:
        text = pooled(all_stats)
        print(text, end="")
        if args.pool:
            Path(args.pool).write_text(text)
            print("wrote %s" % args.pool)


main()
