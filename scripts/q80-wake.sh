# Q80 standby keeps the user service alive. Observe the TV's own power state
# rather than relaunching whenever another application takes focus.
state_dir=$1
exec 8>"$state_dir/wake.lock"
flock -n 8 || exit 0
panel=/sys/class/drm/card0-LVDS-1/dpms
previous=
last_sample=0
pending=0
misses=0
while :; do
  read -r uptime _ < /proc/uptime
  now=${uptime%.*}
  read -r display < "$panel" || display=unknown
  info=$(curl -fsS --max-time 1 http://127.0.0.1:8001/api/v2/ 2>/dev/null) || info=
  case "$display:$info" in
    Off:*|Standby:*|Suspend:*|*'"PowerState":"standby"'*|*'"PowerState":"off"'*) state=off ;;
    On:*'"PowerState":"on"'*) state=on ;;
    *) state=unknown ;;
  esac
  if [ "$state" = unknown ]; then
    misses=$((misses + 1))
  else
    if [ "$state" = off ]; then pending=1; fi
    # The CPU can suspend before it reports off. Uptime includes suspended time.
    if [ "$state" = on ] && [ "$last_sample" -gt 0 ] && [ $((now-last_sample)) -ge 7 ]; then pending=1; fi
    if [ "$state" = on ] && [ "$misses" -ge 3 ] && [ -n "$previous" ]; then pending=1; fi
    previous=$state
    misses=0
  fi
  last_sample=$now
  if [ "$pending" = 1 ] && [ "$state" = on ]; then
    sleep 2
    aul_test open_for_uid DockHome01.Launcher 5001 >/dev/null
    sleep 1
    if aul_test get_status_for_uid DockHome01.Launcher 5001 | grep -q STATUS_FOCUS; then
      printf '%s\n' "$now" > "$state_dir/last-wake"
    fi
    pending=0
  fi
  sleep 2
done
