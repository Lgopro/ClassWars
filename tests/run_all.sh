#!/bin/bash
# Runs every automated check in sequence and prints a summary.
#   bash tests/run_all.sh            (needs godot on PATH and xvfb-run for the screen tests)
#   QUICK=1 bash tests/run_all.sh    (skips the long fuzz/monkey/stress runs)
cd "$(dirname "$0")/.."
LOG=/tmp/cw_all
mkdir -p $LOG
FAILS=0
pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1   (log: $2)"; FAILS=$((FAILS+1)); }
check() { # name, log, grep-for-success, [grep-for-errors]
  if grep -q "$3" "$2" && ! grep -q "SCRIPT ERROR" "$2"; then pass "$1"; else fail "$1" "$2"; fi
}

timeout 900 godot --headless --path . -s tests/run_tests.gd > $LOG/unit.log 2>&1
check "unit tests" $LOG/unit.log " 0 assertion failures"

for t in ui_playthrough ui_decks ui_focus ui_concede ui_mage ui_music; do
  timeout 600 xvfb-run -a -s "-screen 0 ${RES:-1600x900}x24" godot --path . --rendering-driver opengl3 -s tests/$t.gd > $LOG/$t.log 2>&1
  check "$t (desktop)" $LOG/$t.log "0 failure\|failed=0"
done
CW_FREE=1 timeout 600 xvfb-run -a -s "-screen 0 ${RES:-1600x900}x24" godot --path . --rendering-driver opengl3 -s tests/ui_free.gd > $LOG/ui_free.log 2>&1
check "ui_free (free version)" $LOG/ui_free.log "0 failure"
for t in ui_touch ui_concede ui_mage ui_music; do
  CW_TOUCH=1 RES=1200x540 timeout 600 xvfb-run -a -s "-screen 0 ${RES:-1600x900}x24" godot --path . --rendering-driver opengl3 -s tests/$t.gd > $LOG/${t}_touch.log 2>&1
  check "$t (touch)" $LOG/${t}_touch.log "0 failure\|failed=0"
done

# Online
(PORT=8091 CW_FAST_TIMERS=1 CW_QUIET=1 godot --headless --path . res://server/server_main.tscn > $LOG/srv_rules.log 2>&1 &)
sleep 2
timeout 300 godot --headless --path . -s tests/net_rules.gd > $LOG/net_rules.log 2>&1
pkill -f "server_main.tscn" ; sleep 1
if grep -q "^FAIL" $LOG/net_rules.log || ! grep -q "^PASS" $LOG/net_rules.log; then fail "online rules" $LOG/net_rules.log; else pass "online rules ($(grep -c '^PASS' $LOG/net_rules.log) checks)"; fi
GAMES=2 timeout 900 bash tests/net_test.sh > $LOG/net_test.log 2>&1
if grep -q "SCRIPT ERROR\|action error" $LOG/net_test.log || ! grep -q "RESULT" $LOG/net_test.log; then fail "online bot matches" $LOG/net_test.log; else pass "online bot matches"; fi
for mode in "" 1; do
  (PORT=8092 CW_QUIET=1 godot --headless --path . res://server/server_main.tscn > $LOG/srv_ui.log 2>&1 &)
  sleep 2
  (URL=ws://127.0.0.1:8092 NAME=UIBot GAMES=1 godot --headless --path . -s res://tests/net_bot.gd > $LOG/uibot.log 2>&1 &)
  sleep 2
  CW_SERVER_URL=ws://127.0.0.1:8092 CW_TOUCH=$mode timeout 600 xvfb-run -a -s "-screen 0 ${RES:-1600x900}x24" godot --path . --rendering-driver opengl3 -s tests/ui_online.gd > $LOG/ui_online$mode.log 2>&1
  pkill -f "server_main.tscn"; pkill -f net_bot.gd; sleep 1
  check "ui_online ${mode:+(touch)}" $LOG/ui_online$mode.log "0 failure"
done

if [ -z "$QUICK" ]; then
  GAMES=4 timeout 1800 godot --headless --path . -s tests/simulate.gd > $LOG/simulate.log 2>&1
  check "AI vs AI simulation" $LOG/simulate.log "unfinished=0"
  [ -f tests/fuzz.gd ] && { GAMES=${FUZZ_GAMES:-300} timeout 3000 godot --headless --path . -s tests/fuzz.gd > $LOG/fuzz.log 2>&1; check "engine fuzz" $LOG/fuzz.log "fuzz: 0 problem"; }
  [ -f tests/crash_ui.gd ] && { timeout 1800 xvfb-run -a -s "-screen 0 ${RES:-1600x900}x24" godot --path . --rendering-driver opengl3 -s tests/crash_ui.gd > $LOG/crash_ui.log 2>&1; check "UI crash test" $LOG/crash_ui.log "crash_ui: 0 problem"; }
  DURATION=${MONKEY:-180} timeout 1200 xvfb-run -a -s "-screen 0 ${RES:-1600x900}x24" godot --path . --rendering-driver opengl3 -s tests/monkey.gd > $LOG/monkey.log 2>&1
  check "monkey (random input)" $LOG/monkey.log "\[monkey\] DONE\|QUIT confirmed by the player"
  [ -f tests/net_stress.sh ] && { timeout 1800 bash tests/net_stress.sh > $LOG/net_stress.log 2>&1; check "online stress" $LOG/net_stress.log "net_stress: 0 problem"; }
fi
echo "------"
echo "$FAILS failing group(s). Logs in $LOG"
exit $FAILS
