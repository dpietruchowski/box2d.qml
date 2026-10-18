import json
import re
import statistics
import sys
from collections import Counter
from pathlib import Path

REWARD_TYPES = ("item", "lit", "stairs")
SKIPPED_TYPES = ("shot", "view")
SENTINEL_ROW = re.compile(r"^\| (\d+) [^|]*\| (PASS|FAIL|WARN) \|")


def read_jsonl(path):
    return [json.loads(line) for line in path.read_text().splitlines() if line.strip()]


def run_dirs(tag):
    found = []
    for path in Path("tmp/review").glob(tag + "-s*"):
        suffix = path.name[len(tag) + 2:]
        if path.is_dir() and suffix.isdigit():
            found.append((int(suffix), path))
    return sorted(found)


def longest_gap(rewards, game_seconds):
    marks = [0.0] + rewards + [game_seconds]
    start, end = max(zip(marks, marks[1:]), key=lambda pair: pair[1] - pair[0])
    return end - start, start, end


def ball_lives(samples):
    by_ball = {}
    for sample in samples:
        by_ball.setdefault(sample["id"], []).append(sample["t"])
    return [max(times) - min(times) for _, times in sorted(by_ball.items())]


def sentinel_text(run):
    path = run / "sentinels.md"
    if not path.exists():
        return "none"
    failed = []
    warned = []
    for line in path.read_text().splitlines():
        match = SENTINEL_ROW.match(line)
        if not match:
            continue
        number, status = match.groups()
        if status == "FAIL":
            failed.append(number)
        if status == "WARN":
            warned.append(number)
    text = "FAIL " + ", ".join(failed) if failed else "PASS"
    if warned:
        text += "; WARN " + ", ".join(warned)
    return text


def summarize(seed, run):
    events = read_jsonl(run / "events-g01.jsonl")
    samples = [record for record in read_jsonl(run / "trace-g01.jsonl") if record.get("k") == "t"]
    timed = [event for event in events if event["type"] not in SKIPPED_TYPES]
    ends = [event["t"] for event in timed if event["type"] == "end"]
    game_seconds = ends[-1] if ends else max(event["t"] for event in timed)
    rewards = sorted(event["t"] for event in timed if event["type"] in REWARD_TYPES)
    gap, gap_start, gap_end = longest_gap(rewards, game_seconds)
    lit = [event["t"] for event in timed if event["type"] == "lit" and event["detail"] == "f1"]
    stairs = [event["t"] for event in timed if event["type"] == "stairs" and event["detail"] == "f1"]
    zones = Counter()
    for event in timed:
        if event["type"] == "drain":
            zones[str(event["detail"]).replace(", saved", "")] += 1
    return {
        "seed": seed,
        "game": game_seconds,
        "lives": ball_lives(samples),
        "per_minute": len(rewards) / (game_seconds / 60) if game_seconds > 0 else 0,
        "lit": lit[0] if lit else None,
        "stairs": stairs[0] if stairs else None,
        "gap": (gap, gap_start, gap_end),
        "zones": ", ".join("%s %d" % item for item in sorted(zones.items())) or "none",
        "sentinels": sentinel_text(run),
    }


def fmt_time(value):
    return "—" if value is None else "%.1f" % value


def median_text(values, unit=""):
    return "—" if not values else "%.1f%s" % (statistics.median(values), unit)


def main():
    tag = sys.argv[1]
    runs = run_dirs(tag)
    if not runs:
        print("no runs named %s-s<seed> in tmp/review" % tag)
        sys.exit(1)
    rows = [summarize(seed, run) for seed, run in runs]
    lines = [
        "# Summary %s" % tag,
        "",
        "| seed | game s | ball lives s | rewards/min | parter lit s | stairs s | longest gap without reward s | drains by zone | sentinels |",
        "| --- | --- | --- | --- | --- | --- | --- | --- | --- |",
    ]
    for row in rows:
        gap, gap_start, gap_end = row["gap"]
        lines.append("| %d | %.1f | %s | %.2f | %s | %s | %.1f (t %.1f to %.1f) | %s | %s |" % (
            row["seed"], row["game"],
            " / ".join("%.1f" % life for life in row["lives"]) or "none",
            row["per_minute"], fmt_time(row["lit"]), fmt_time(row["stairs"]),
            gap, gap_start, gap_end, row["zones"], row["sentinels"],
        ))
    lives = [life for row in rows for life in row["lives"]]
    lit = [row["lit"] for row in rows if row["lit"] is not None]
    stairs = [row["stairs"] for row in rows if row["stairs"] is not None]
    failed = [row for row in rows if row["sentinels"].startswith("FAIL")]
    lines.extend([
        "",
        "Medians over %d runs: game %s, rewards/min %s, longest gap without reward %s, ball life %s (%d balls)." % (
            len(rows),
            median_text([row["game"] for row in rows], " s"),
            "—" if not rows else "%.2f" % statistics.median([row["per_minute"] for row in rows]),
            median_text([row["gap"][0] for row in rows], " s"),
            median_text(lives, " s"), len(lives),
        ),
        "Parter lit in %d of %d runs (median t %s); stairs opened in %d of %d runs (median t %s)." % (
            len(lit), len(rows), median_text(lit, " s"),
            len(stairs), len(rows), median_text(stairs, " s"),
        ),
        "Sentinels FAIL in %d of %d runs." % (len(failed), len(rows)),
    ])
    text = "\n".join(lines) + "\n"
    (Path("tmp/review") / (tag + "-summary.md")).write_text(text)
    print(text, end="")
    print("written tmp/review/%s-summary.md" % tag)


main()
