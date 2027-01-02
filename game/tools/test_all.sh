#!/bin/zsh
# Runs SOFOSTAP's tests side by side, without a window and faster than real time.
#   game/tools/test_all.sh            everything
#   game/tools/test_all.sh roam ch6   only the ones whose name contains one of these words
# AT_ONCE=4 (default 6) sets how many run together. Logs go to a temp folder, printed at the end.
# --fixed-fps lets Godot step as fast as the computer can instead of waiting for the clock.
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
GAME=${0:A:h:h}
AT_ONCE=${AT_ONCE:-6}
OUT=$(mktemp -d); mkdir -p $OUT/shots
LIMIT=${LIMIT:-420}
F=$OUT/shots
PIDS=()
TESTS=(
  "ch5 SOFO_LEVEL=chapter5 SOFO_CHTEST=$F" "ch7 SOFO_LEVEL=chapter7 SOFO_CHTEST=$F" "ch6 SOFO_LEVEL=chapter6 SOFO_CHTEST=$F"
  "ch4 SOFO_LEVEL=chapter4 SOFO_CHTEST=$F" "ch3 SOFO_LEVEL=chapter3 SOFO_CHTEST=$F" "ch2 SOFO_LEVEL=chapter2 SOFO_CHTEST=$F"
  "ch1 SOFO_LEVEL=mission SOFO_MISSIONTEST=$F" "ch1_story SOFO_LEVEL=mission SOFO_CH1TEST=$F" "battle SOFO_LEVEL=battle SOFO_BATTLETEST=1" "shore SOFO_LEVEL=shore SOFO_AUTOTEST=1"
  "sheepy SOFO_LEVEL=shore SOFO_SHEEPYTEST=$F"
  "paddington SOFO_LEVEL=shore SOFO_KITTEST=$F SOFO_WHO=paddington" "waddle SOFO_LEVEL=shore SOFO_KITTEST=$F SOFO_WHO=waddle" "pal SOFO_LEVEL=shore SOFO_KITTEST=$F SOFO_WHO=pal"
  "touch SOFO_TOUCHTEST=1 SOFO_TOUCH_UI=1" "worldmap SOFO_LEVEL=worldmap SOFO_MAPTEST=1" "moonlitmap SOFO_LEVEL=moonlitmap SOFO_MAPTEST=1"
  "title SOFO_LEVEL=title SOFO_TITLETEST=$F"
  "photo SOFO_LEVEL=quincer SOFO_PHOTOTEST=$F SOFO_TOUCH_UI=1" "photo_battle SOFO_LEVEL=battle SOFO_PHOTOTEST=$F SOFO_TOUCH_UI=1" "photo_ch1 SOFO_LEVEL=mission SOFO_PHOTOTEST=$F SOFO_TOUCH_UI=1"
  "screens SOFO_LEVEL=chapter3 SOFO_SCREENTEST=$F SOFO_TOUCH_UI=1"
  "roam_world SOFO_LEVEL=glenwood SOFO_CHTEST=$F SOFO_PART=a" "roam_jobs SOFO_LEVEL=glenwood SOFO_CHTEST=$F SOFO_PART=b SOFO_ALLJOBS=1"
  "roam_room SOFO_LEVEL=glenwood SOFO_CHTEST=$F SOFO_PART=c" "roam_castle SOFO_LEVEL=glenwood SOFO_CHTEST=$F SOFO_PART=f" "roam_games SOFO_LEVEL=glenwood SOFO_CHTEST=$F SOFO_PART=d"
  "quincer_world SOFO_LEVEL=quincer SOFO_CHTEST=$F SOFO_PART=a" "quincer_jobs SOFO_LEVEL=quincer SOFO_CHTEST=$F SOFO_PART=b SOFO_ALLJOBS=1"
  "quincer_games SOFO_LEVEL=quincer SOFO_CHTEST=$F SOFO_PART=d" "quincer_spots SOFO_LEVEL=quincer SOFO_SOLIDAUDIT=1"
  "balaria_world SOFO_LEVEL=balaria SOFO_CHTEST=$F SOFO_PART=a" "balaria_jobs SOFO_LEVEL=balaria SOFO_CHTEST=$F SOFO_PART=b SOFO_ALLJOBS=1"
  "balaria_games SOFO_LEVEL=balaria SOFO_CHTEST=$F SOFO_PART=d" "balaria_spots SOFO_LEVEL=balaria SOFO_SOLIDAUDIT=1"
  "roam_extras SOFO_LEVEL=glenwood SOFO_CHTEST=$F SOFO_PART=e" "quincer_extras SOFO_LEVEL=quincer SOFO_CHTEST=$F SOFO_PART=e"
  "balaria_extras SOFO_LEVEL=balaria SOFO_CHTEST=$F SOFO_PART=e"
  "orlov_world SOFO_LEVEL=orlov SOFO_CHTEST=$F SOFO_PART=a" "orlov_jobs SOFO_LEVEL=orlov SOFO_CHTEST=$F SOFO_PART=b SOFO_ALLJOBS=1"
  "orlov_games SOFO_LEVEL=orlov SOFO_CHTEST=$F SOFO_PART=d" "orlov_spots SOFO_LEVEL=orlov SOFO_SOLIDAUDIT=1"
  "orlov_extras SOFO_LEVEL=orlov SOFO_CHTEST=$F SOFO_PART=e"
  "roam_spots SOFO_LEVEL=glenwood SOFO_SOLIDAUDIT=1"
  "storm_good SOFO_LEVEL=storm10 SOFO_STORMTEST=$F SOFO_BOT=good" "storm_clumsy SOFO_LEVEL=storm10 SOFO_STORMTEST=$F SOFO_BOT=clumsy" "storm_idle SOFO_LEVEL=storm10 SOFO_STORMTEST=$F SOFO_BOT=idle" "ferry SOFO_LEVEL=ferry10 SOFO_FILMTEST=$F"
  "dragon SOFO_LEVEL=shore SOFO_DRAGONTEST=$F"
)
for i in 1 2 3; do TESTS+=("moves$i SOFO_FXTEST=1 SOFO_SLICE=$i/3"); done
for i in 1 2 3 4 5 6; do TESTS+=("gadgets$i SOFO_GADGETTEST=$F SOFO_SLICE=$i/6"); done

one() {  # name env...
  local name=$1; shift
  env "$@" $GODOT --headless --fixed-fps 60 --path $GAME > $OUT/$name.log 2>&1 &
  local pid=$! n=0 why=""
  while kill -0 $pid 2>/dev/null; do
    sleep 0.5; n=$((n+1))
    if grep -q "SCRIPT ERROR" $OUT/$name.log; then sleep 1; why="script error"; kill $pid 2>/dev/null; break; fi
    if [ $n -gt $((LIMIT*2)) ]; then why="still going after ${LIMIT}s"; kill $pid 2>/dev/null; break; fi
  done
  wait $pid 2>/dev/null; local code=$?
  grep -q "SCRIPT ERROR" $OUT/$name.log && why="script error"
  [ -z "$why" ] && [ $code -ne 0 ] && why="exit $code"
  [ -z "$why" ] && grep -qE "(^| )FAIL|TEST FAILED|SPAWNCHECK blocked|LEGCHECK" $OUT/$name.log && why="a check failed"
  if [ -z "$why" ]; then echo "ok    $name ($((n/2))s)"; else echo "FAIL  $name: $why"; grep -E "SCRIPT ERROR|FAIL|CHECK .*blocked" -A2 $OUT/$name.log | head -6; fi | tee -a $OUT/summary
}
for t in $TESTS; do
  if [ $# -gt 0 ]; then hit=""; for w in "$@"; do [[ ${t%% *} == *$w* ]] && hit=1; done; [ -z "$hit" ] && continue; fi
  while :; do  # counted by process id: `jobs` comes back empty in some shells, and then all of them start at once
    LIVE=(); for q in $PIDS; do kill -0 $q 2>/dev/null && LIVE+=($q); done; PIDS=($LIVE)
    [ ${#PIDS} -lt $AT_ONCE ] && break; sleep 0.2
  done
  one ${=t} &
  PIDS+=($!)
done
wait
echo "$(grep -c '^ok' $OUT/summary) passed, $(grep -c '^FAIL' $OUT/summary) failed · logs in $OUT"
! grep -q '^FAIL' $OUT/summary
