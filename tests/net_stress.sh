#!/bin/bash
# Online stress test: a fast-timer server + tests/net_stress.gd. Checks the server log for script errors.
cd "$(dirname "$0")/.."
PORT=8093 CW_FAST_TIMERS=1 godot --headless --path . res://server/server_main.tscn > /tmp/cw_stress_server.log 2>&1 &
SERVER=$!
sleep 2
URL=ws://127.0.0.1:8093 CLIENTS=${CLIENTS:-30} SECONDS=${SECONDS_RUN:-120} timeout 600 godot --headless --path . -s res://tests/net_stress.gd 2>&1 | grep -v "^WARNING\|^ *at: "
if kill -0 $SERVER 2>/dev/null; then echo "[stress] server still running"; else echo "PROBLEM server process died"; fi
kill $SERVER 2>/dev/null
N=$(grep -c "SCRIPT ERROR" /tmp/cw_stress_server.log)
echo "[stress] server script errors: $N"
grep -m5 -A2 "SCRIPT ERROR" /tmp/cw_stress_server.log
