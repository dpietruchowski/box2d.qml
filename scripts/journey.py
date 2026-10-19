import os
import re
import subprocess
import sys
import tempfile
import threading

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP = os.path.join(ROOT, sys.argv[1] if len(sys.argv) > 1 else "build-desktop/src/box2d_app")
TIMEOUT = int(sys.argv[2]) if len(sys.argv) > 2 else 240
NOISE = re.compile(r"WARNING|CRITICAL|FATAL|TypeError|ReferenceError|is not a function|Cannot read|Binding loop")


def main():
    config = tempfile.mkdtemp(prefix="journey-")
    env = dict(os.environ)
    env.update({
        "QT_QPA_PLATFORM": "offscreen",
        "XDG_CONFIG_HOME": config,
        "QML_XHR_ALLOW_FILE_READ": "1",
        "QML_XHR_ALLOW_FILE_WRITE": "1",
        "LIGHTHOUSE_ROOT": os.path.join(ROOT, "src/qml/tools/JourneyCheck.qml"),
    })
    process = subprocess.Popen([APP], cwd=ROOT, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                               text=True, errors="replace")
    place = "start"
    warnings = {}
    verdict = None
    failure = None
    timer = threading.Timer(TIMEOUT, process.kill)
    timer.start()
    try:
        for line in process.stdout:
            line = line.rstrip()
            if "JOURNEY " in line:
                text = line.split("JOURNEY ", 1)[1]
                print(text, flush=True)
                if text.startswith("enter "):
                    place = "floor " + text.split()[1]
                continue
            if line.endswith("ALL OK"):
                verdict = "ALL OK"
            elif "FAIL " in line:
                failure = failure or line.split("FAIL ", 1)[1]
            elif NOISE.search(line):
                warnings.setdefault(place, []).append(line)
        process.wait()
    finally:
        timer.cancel()
    if process.returncode < 0 and not failure:
        failure = "killed after %d s (signal %d)" % (TIMEOUT, -process.returncode)
    for where, lines in warnings.items():
        print("%s: %d log problems, first: %s" % (where, len(lines), lines[0]))
    if failure:
        print("FAIL " + failure)
        return 1
    if verdict != "ALL OK":
        print("FAIL the tool ended without a verdict (exit %s)" % process.returncode)
        return 1
    if warnings:
        print("FAIL log problems on " + ", ".join(warnings))
        return 1
    print("ALL OK")
    return 0


sys.exit(main())
