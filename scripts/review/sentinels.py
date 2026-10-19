import json
import math
import statistics
import sys
from collections import Counter
from pathlib import Path

from PIL import Image

EXPLAINING_TYPES = ("launch", "lost", "drain", "climb", "fall", "start")
REWARD_TYPES = ("item", "lit", "stairs")
SKIPPED_TYPES = ("shot", "view")
MIN_JUMP = 40
JUMP_FACTOR = 2.5
EVENT_WINDOW = 0.1
EMPTY_FRACTION = 0.97
TABLE_TOP = 0.095
TABLE_BOTTOM = 0.956
REWARD_GAP_WARN = 20
LIFE_MEDIAN_WARN = 15
LIFE_SHORT_WARN = 8


def read_jsonl(path):
    return [json.loads(line) for line in path.read_text().splitlines() if line.strip()]


def tracks(samples):
    by_ball = {}
    for sample in samples:
        by_ball.setdefault(sample["id"], []).append(sample)
    return sorted(by_ball.items())


def table_fraction(path):
    image = Image.open(path).convert("RGB")
    top = round(image.height * TABLE_TOP)
    bottom = round(image.height * TABLE_BOTTOM)
    region = image.crop((0, top, image.width, bottom))
    colour, count = Counter(region.getdata()).most_common(1)[0]
    return colour, count / (region.width * region.height)


def check_table(out, shots):
    details = []
    empty = []
    for name in [shots[1], shots[len(shots) // 2]]:
        colour, fraction = table_fraction(out / name)
        details.append("%s: one colour %s covers %.1f%% of the table" % (name, colour, fraction * 100))
        if fraction > EMPTY_FRACTION:
            empty.append(name)
    if empty:
        return "FAIL", "table not drawn in %s" % ", ".join(empty), details
    return "PASS", "both sampled frames show the table", details


def check_teleport(samples, events):
    explained = []
    unexplained = []
    for ball, track in tracks(samples):
        for before, after in zip(track, track[1:]):
            if before["floor"] != after["floor"]:
                continue
            dt = after["t"] - before["t"]
            if dt <= 0:
                continue
            jump = math.hypot(after["x"] - before["x"], after["y"] - before["y"])
            speed = max(math.hypot(before["vx"], before["vy"]), math.hypot(after["vx"], after["vy"]))
            limit = max(MIN_JUMP, JUMP_FACTOR * speed * dt)
            if jump <= limit:
                continue
            text = "ball %s, t %.2f to %.2f, floor %s, (%.0f, %.0f) to (%.0f, %.0f), jump %.0f px, limit %.0f px" % (
                ball, before["t"], after["t"], before["floor"],
                before["x"], before["y"], after["x"], after["y"], jump, limit,
            )
            reasons = [
                event for event in events
                if event["type"] in EXPLAINING_TYPES and before["t"] - EVENT_WINDOW <= event["t"] <= after["t"] + EVENT_WINDOW
            ]
            if reasons:
                explained.append("explained: %s, by %s" % (
                    text, ", ".join("%s at %.2f (%s)" % (event["type"], event["t"], event["detail"]) for event in reasons),
                ))
            else:
                unexplained.append("UNEXPLAINED: " + text)
    if unexplained:
        return "FAIL", "%d unexplained position jumps" % len(unexplained), unexplained + explained
    return "PASS", "%d position jumps, all explained" % len(explained), explained


def check_stuck(events):
    stuck = [event for event in events if event["type"] == "stuck"]
    details = ["t=%.2f floor %s (x=%.0f, y=%.0f) %s" % (event["t"], event["floor"], event["x"], event["y"], event["detail"]) for event in stuck]
    if stuck:
        return "FAIL", "%d stuck events" % len(stuck), details
    return "PASS", "no stuck events", details


def check_start(events):
    launches = [event["t"] for event in events if event["type"] == "launch"]
    first = min(launches) if launches else None
    where = "no launch event" if first is None else "first launch at %.2f" % first
    early = [
        event for event in events
        if event["type"] in REWARD_TYPES and (first is None or event["t"] < first)
    ]
    details = ["t=%.2f %s %s" % (event["t"], event["type"], event["detail"]) for event in early]
    if early:
        return "FAIL", "%d item/lit/stairs before the first launch (%s)" % (len(early), where), details
    return "PASS", "no item/lit/stairs before the first launch (%s)" % where, details


def check_crash(out):
    log = out / "run.log"
    lines = log.read_text().splitlines() if log.exists() else []
    if any(line.strip() == "exit 0" for line in lines):
        return "PASS", "run.log has exit 0", []
    return "FAIL", "run.log has no exit 0 line", ["crash log: %s" % (out / "crash.log")]


def check_rhythm(samples, events):
    ends = [event["t"] for event in events if event["type"] == "end"]
    timed = [event["t"] for event in events if event["type"] not in SKIPPED_TYPES]
    game_seconds = ends[-1] if ends else (max(timed) if timed else 0)
    rewards = sorted(event["t"] for event in events if event["type"] in REWARD_TYPES)
    marks = [0.0] + rewards + [game_seconds]
    start, end = max(zip(marks, marks[1:]), key=lambda pair: pair[1] - pair[0])
    details = []
    if end - start > REWARD_GAP_WARN:
        details.append("no reward for %.1f s (t %.1f to %.1f)" % (end - start, start, end))
    launches = sorted(event["t"] for event in events if event["type"] == "launch")
    losses = sorted(event["t"] for event in events if event["type"] == "lost")
    lives = []
    for start in launches:
        later = [t for t in losses if t >= start]
        if later:
            lives.append(later[0] - start)
    notes = []
    if lives:
        notes.append("ball life after launch: %s s" % ", ".join("%.1f" % life for life in lives))
        middle = statistics.median(lives)
        if middle < LIFE_MEDIAN_WARN:
            details.append("median ball life %.1f s is under %d s" % (middle, LIFE_MEDIAN_WARN))
        for life in lives:
            if life < LIFE_SHORT_WARN:
                details.append("a ball was lost %.1f s after launch (under %d s)" % (life, LIFE_SHORT_WARN))
    if details:
        return "WARN", "%d rhythm notes" % len(details), details + notes
    return "PASS", "no reward gap over %d s, median ball life over %d s, no ball lost under %d s" % (
        REWARD_GAP_WARN, LIFE_MEDIAN_WARN, LIFE_SHORT_WARN), notes


def main():
    out = Path(sys.argv[1])
    events = read_jsonl(out / "events-g01.jsonl")
    samples = [record for record in read_jsonl(out / "trace-g01.jsonl") if record.get("k") == "t"]
    shots = [event["detail"] for event in events if event["type"] == "shot"]
    results = [
        ("1 empty table",) + check_table(out, shots),
        ("2 teleport",) + check_teleport(samples, events),
        ("3 stuck",) + check_stuck(events),
        ("4 start",) + check_start(events),
        ("5 crash",) + check_crash(out),
        ("6 rhythm",) + check_rhythm(samples, events),
    ]
    overall = "FAIL" if any(status == "FAIL" for _, status, _, _ in results) else "PASS"
    lines = [
        "# Sentinels %s" % out.name,
        "",
        "Overall: %s" % overall,
        "",
        "| check | result | summary |",
        "| --- | --- | --- |",
    ]
    lines.extend("| %s | %s | %s |" % (label, status, summary) for label, status, summary, _ in results)
    for label, status, summary, details in results:
        lines.extend(["", "## %s: %s" % (label, status), "", summary])
        lines.extend("- " + detail for detail in details)
    (out / "sentinels.md").write_text("\n".join(lines) + "\n")
    print("sentinels %s: %s (%s)" % (out.name, overall, ", ".join("%s %s" % (label.split()[0], status) for label, status, _, _ in results)))
    sys.exit(1 if overall == "FAIL" else 0)


main()
