#!/bin/bash
# End-to-end online test: starts a server and two bot clients that play full matches.
cd "$(dirname "$0")/.."
PORT=8090 CW_QUIET=1 godot --headless --path . res://server/server_main.tscn > /tmp/cw_server.log 2>&1 &
SERVER=$!
sleep 2
NAME=Alice TARGET=Bob GAMES=${GAMES:-3} godot --headless --path . -s res://tests/net_bot.gd > /tmp/cw_bot1.log 2>&1 &
B1=$!
NAME=Bob GAMES=${GAMES:-3} CUSTOM=1 godot --headless --path . -s res://tests/net_bot.gd > /tmp/cw_bot2.log 2>&1 &
B2=$!
wait $B1 $B2
kill $SERVER
grep -h "RESULT\|SCRIPT ERROR\|action error" /tmp/cw_bot1.log /tmp/cw_bot2.log
grep -h "SCRIPT ERROR" /tmp/cw_server.log
