import json
import subprocess
import sys
from collections import Counter
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FPS = 4
GIF_SECONDS = 40
GIF_WIDTH = 360
GIF_COLORS = 64
COLUMNS = 4
ROWS = 3
CELLS = COLUMNS * ROWS
CELL_WIDTH = 240
CAPTION_HEIGHT = 30
PRE_EVENT_SECONDS = 1.0
SKIPPED_TYPES = ("shot", "view")
REWARD_TYPES = ("item", "lit", "stairs")
PRIORITY = [
    (("lost",), -PRE_EVENT_SECONDS),
    (("stuck", "nudge"), 0.0),
    (("item", "lit", "stairs"), 0.0),
    (("drain",), -PRE_EVENT_SECONDS),
]
BACKGROUND = (16, 16, 16)
START_COLOR = (40, 150, 255)
END_COLOR = (255, 70, 40)


def load_events(out, game):
    path = out / ("events-g%02d.jsonl" % game)
    return [json.loads(line) for line in path.read_text().splitlines() if line.strip()]


def load_frames(out, events):
    frames = [(event["t"], out / event["detail"]) for event in events if event["type"] == "shot"]
    if not frames:
        raise SystemExit("no shot events in " + str(out))
    missing = [str(path) for _, path in frames if not path.exists()]
    if missing:
        raise SystemExit("missing %d frames, first %s" % (len(missing), missing[0]))
    return frames


def nearest(frames, t):
    return min(range(len(frames)), key=lambda index: abs(frames[index][0] - t))


def free_nearest(frames, picks, t):
    order = sorted(range(len(frames)), key=lambda index: abs(frames[index][0] - t))
    return next((index for index in order if index not in picks), None)


def caption(frames, index, text):
    return ("t=%.1fs %s" % (frames[index][0], text)).rstrip()


def label(event):
    kind = event["type"]
    detail = str(event["detail"]).replace(" outlane", "")
    return ("%s %s" % (kind, detail)).strip()


def pick_frames(events, frames):
    picks = {}

    def take(index, text):
        if index not in picks and len(picks) < CELLS:
            picks[index] = caption(frames, index, text)

    take(0, "start")
    for event in events:
        if event["type"] == "launch":
            index = nearest(frames, event["t"])
            take(index, label(event))
            break
    for types, shift in PRIORITY:
        for event in events:
            if event["type"] not in types:
                continue
            index = nearest(frames, event["t"] + shift)
            text = label(event)
            if shift:
                text = "%s in %d s" % (text, PRE_EVENT_SECONDS)
            take(index, text)
    needed = CELLS - len(picks)
    duration = frames[-1][0]
    for step in range(needed):
        index = free_nearest(frames, picks, duration * (step + 0.5) / needed)
        if index is not None:
            take(index, "")
    return sorted(picks.items())


def build_sheet(frames, picks, path):
    first = Image.open(frames[0][1])
    cell_height = round(first.height * CELL_WIDTH / first.width)
    row_height = cell_height + CAPTION_HEIGHT
    sheet = Image.new("RGB", (COLUMNS * CELL_WIDTH, ROWS * row_height), BACKGROUND)
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(size=14)
    for slot, (index, text) in enumerate(picks):
        left = (slot % COLUMNS) * CELL_WIDTH
        top = (slot // COLUMNS) * row_height
        image = Image.open(frames[index][1]).convert("RGB")
        image = image.resize((CELL_WIDTH, cell_height), Image.Resampling.LANCZOS)
        sheet.paste(image, (left, top))
        draw.rectangle((left, top + cell_height, left + CELL_WIDTH - 1, top + row_height - 1), fill=BACKGROUND)
        draw.text((left + 6, top + cell_height + 7), text, fill=(240, 240, 240), font=font)
    sheet.save(path)


def build_gif(frames, path):
    images = []
    for t, frame_path in frames:
        if t >= GIF_SECONDS:
            break
        image = Image.open(frame_path).convert("RGB")
        height = round(image.height * GIF_WIDTH / image.width)
        resized = image.resize((GIF_WIDTH, height), Image.Resampling.LANCZOS)
        images.append(resized.quantize(colors=GIF_COLORS))
    images[0].save(path, save_all=True, append_images=images[1:], duration=round(1000 / FPS), loop=0)
    return len(images)


def build_video(out, game, path):
    pattern = str(out / "shots" / ("g%02d-*.png" % game))
    subprocess.run([
        "ffmpeg", "-y", "-loglevel", "error", "-framerate", str(FPS), "-pattern_type", "glob", "-i", pattern,
        "-vf", "scale=trunc(iw/2)*2:trunc(ih/2)*2", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(path),
    ], check=True)


def longest_gap(times, game_seconds):
    marks = [0.0] + sorted(times) + [game_seconds]
    start, end = max(zip(marks, marks[1:]), key=lambda pair: pair[1] - pair[0])
    return end - start, start, end


def describe_position(event):
    return "(x=%.0f, y=%.0f)" % (event["x"], event["y"])


def write_timeline(out, events, frames, path):
    timed = [event for event in events if event["type"] not in SKIPPED_TYPES]
    ends = [event for event in timed if event["type"] == "end"]
    game_seconds = ends[-1]["t"] if ends else (timed[-1]["t"] if timed else 0)
    reason = ends[-1]["detail"] if ends else "no end event"
    rewards = [event["t"] for event in timed if event["type"] in REWARD_TYPES]
    per_minute = len(rewards) / (game_seconds / 60) if game_seconds > 0 else 0
    any_gap, any_start, any_end = longest_gap([event["t"] for event in timed if event["type"] != "end"], game_seconds)
    reward_gap, reward_start, reward_end = longest_gap(rewards, game_seconds)
    zones = Counter()
    saved = 0
    for event in timed:
        if event["type"] == "drain":
            detail = str(event["detail"])
            zones[detail.replace(", saved", "")] += 1
            if detail.endswith("saved"):
                saved += 1
    kinds = Counter(event["type"] for event in timed)
    lines = [
        "# Timeline %s" % out.name,
        "",
        "t = seconds from the game start (same clock as trace-gNN.jsonl). x, y = floor-local position of the main ball.",
        "",
        "- game: %.1f s, end: %s" % (game_seconds, reason),
        "- frames: %d shots (one every 0.25 s)" % len(frames),
        "- rewards (item, lit, stairs): %d, %.2f per minute" % (len(rewards), per_minute),
        "- longest gap without any event: %.1f s (t %.1f to %.1f)" % (any_gap, any_start, any_end),
        "- longest gap without a reward: %.1f s (t %.1f to %.1f)" % (reward_gap, reward_start, reward_end),
        "- drains by zone: %s" % (", ".join("%s %d" % item for item in sorted(zones.items())) or "none"),
        "- drains returned by the ball save: %d" % saved,
        "- event counts: %s" % (", ".join("%s %d" % item for item in sorted(kinds.items())) or "none"),
        "",
        "## Events",
        "",
    ]
    for event in timed:
        if event["type"] == "end":
            continue
        lines.append("t=%7.2f  f%s  %-8s %s %s" % (event["t"], event["floor"], event["type"], event["detail"], describe_position(event)))
    path.write_text("\n".join(lines) + "\n")


def ramp(fraction):
    return tuple(round(a + (b - a) * fraction) for a, b in zip(START_COLOR, END_COLOR)) + (235,)


def to_pixel(view, x, y, floor):
    world_y = y + (floor - 1) * view["floorHeight"]
    stage_x = view["fieldWidth"] / 2 + x
    stage_y = view["fieldTop"] - world_y
    px = view["origin"][0] + (stage_x * view["right"][0] + stage_y * view["up"][0]) / 100
    py = view["origin"][1] + (stage_x * view["right"][1] + stage_y * view["up"][1]) / 100
    return px, py


def mark(draw, point, radius, color, width=2):
    x, y = point
    draw.ellipse((x - radius, y - radius, x + radius, y + radius), outline=color, width=width)


def cross(draw, point, size, color):
    x, y = point
    draw.line((x - size, y - size, x + size, y + size), fill=color, width=2)
    draw.line((x - size, y + size, x + size, y - size), fill=color, width=2)


def draw_path(out, game, events, frames, path):
    views = [event["detail"] for event in events if event["type"] == "view"]
    if not views:
        raise SystemExit("no view event in " + str(out))
    view = views[0]
    samples = [json.loads(line) for line in (out / ("trace-g%02d.jsonl" % game)).read_text().splitlines() if line.strip()]
    samples = [record for record in samples if record.get("k") == "t"]
    on_floor = [record for record in samples if record["floor"] == 1]
    base = Image.open(frames[0][1]).convert("RGBA")
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    last = {}
    span = max(on_floor[-1]["t"] - on_floor[0]["t"], 1e-6) if on_floor else 1
    start_time = on_floor[0]["t"] if on_floor else 0
    for record in on_floor:
        point = to_pixel(view, record["x"], record["y"], record["floor"])
        previous = last.get(record["id"])
        if previous is not None:
            fraction = (record["t"] - start_time) / span
            draw.line((previous[0], previous[1], point[0], point[1]), fill=ramp(fraction), width=2)
        last[record["id"]] = point
    if on_floor:
        mark(draw, to_pixel(view, on_floor[0]["x"], on_floor[0]["y"], 1), 7, (80, 255, 120, 255), 3)
        mark(draw, to_pixel(view, on_floor[-1]["x"], on_floor[-1]["y"], 1), 7, (255, 255, 255, 255), 3)
    for event in events:
        if event["type"] not in ("drain", "lost", "item", "lit", "stairs") or event["floor"] != 1:
            continue
        point = to_pixel(view, event["x"], event["y"], 1)
        if event["type"] == "drain":
            cross(draw, point, 5, (255, 60, 60, 255))
        elif event["type"] == "lost":
            mark(draw, point, 9, (255, 80, 255, 255), 3)
        else:
            mark(draw, point, 4, (255, 230, 60, 255), 4)
    font = ImageFont.load_default(size=13)
    legend = "start green, end white, drain X, lost ring, reward yellow, blue to red = time"
    draw.rectangle((0, 0, base.width, 22), fill=(0, 0, 0, 170))
    draw.text((6, 4), legend, fill=(255, 255, 255, 255), font=font)
    Image.alpha_composite(base, overlay).convert("RGB").save(path)
    return len(on_floor), len(samples) - len(on_floor)


def main():
    out = Path(sys.argv[1])
    game = int(sys.argv[2])
    events = load_events(out, game)
    frames = load_frames(out, events)
    picks = pick_frames(events, frames)
    build_sheet(frames, picks, out / "sheet.png")
    gif_frames = build_gif(frames, out / "review.gif")
    build_video(out, game, out / "review.mp4")
    write_timeline(out, events, frames, out / "timeline.md")
    drawn, skipped = draw_path(out, game, events, frames, out / "path.png")
    for name in ("review.mp4", "review.gif", "sheet.png", "timeline.md", "path.png"):
        print("%-12s %10d bytes" % (name, (out / name).stat().st_size))
    print("frames %d, gif frames %d, sheet cells %d" % (len(frames), gif_frames, len(picks)))
    print("path samples on floor 1 %d, skipped other floors %d" % (drawn, skipped))
    result = subprocess.run([sys.executable, str(Path(__file__).with_name("sentinels.py")), str(out)], check=False)
    print("sentinels exit code %d" % result.returncode)


main()
