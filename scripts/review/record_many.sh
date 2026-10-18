#!/bin/bash
tag="$1"
phone="${2:-0}"
shift 2
for seed in "$@"; do
    bash scripts/review/record.sh "$tag-s$seed" "$phone" "$seed"
done
python3 scripts/review/summary.py "$tag"
