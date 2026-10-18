#!/bin/bash
run="$1"
phone="${2:-0}"
dir="tmp/review/$run"
mkdir -p "$dir/xdg" "$dir/shots"
before=0
if [ -f box2d_app.log ]; then
    before=$(stat -c %s box2d_app.log)
fi
start=$(date +%s)
env XDG_CONFIG_HOME="$dir/xdg" QML_XHR_ALLOW_FILE_WRITE=1 LIGHTHOUSE_ROOT=src/qml/tools/GameBot.qml QT_QPA_PLATFORM=offscreen \
    LIGHTHOUSE_ARGS="skill=average,games=1,seed=7,floor=1,speed=1,shots=0.25,trace=1,events=1,phone=$phone,out=$dir" \
    timeout 1200 build-desktop/src/box2d_app > "$dir/run.log" 2>&1
code=$?
echo "exit $code" >> "$dir/run.log"
tail -c +$((before + 1)) box2d_app.log > "$dir/box2d_app.log"
if [ "$code" -ne 0 ]; then
    cp "$dir/run.log" "$dir/crash.log"
fi
end=$(date +%s)
echo "seconds $((end - start))" > "$dir/timing.txt"
python3 scripts/review/make_review.py "$dir" 1
