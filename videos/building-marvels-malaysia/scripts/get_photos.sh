#!/bin/bash
# Starts the photo download in the background; log in photos/log.txt
cd "$(dirname "$0")/.." && mkdir -p photos
[ -n "$WIKIMEDIA_CONTACT" ] || { echo "Set WIKIMEDIA_CONTACT first."; exit 1; }
nohup python3 scripts/commons.py photos > photos/log.txt 2>&1 &
sleep 12; cat photos/log.txt; echo "Running in the background."
