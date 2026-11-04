# For the QE49Q80TATXXU Smart Control. Run as a background process on the TV.
# Listen alongside Samsung's handler, without grabbing the input device.
set -u
if [ "${2:-}" = --boot ]; then
  mkdir -p "$1" || exit 1
  # The delayed target can start alongside TV services on this firmware.
  while [ ! -e /run/user/5001/systemd/delayed.target.done ]; do sleep 1; done
  if [ ! -f "$1/launched" ]; then
    aul_test open_for_uid DockHome01.Launcher 5001 >/dev/null
    sleep 2
    aul_test get_status_for_uid DockHome01.Launcher 5001 | grep -q STATUS_FOCUS || exit 1
    touch "$1/launched"
  fi
fi
exec 9>"$1/lock"
flock -n 9 || exit 0
echo "$$" > "$1/pid"
trap 'rm -f "$1/pid"' EXIT
trap 'exit 0' TERM
if [ "${2:-}" = --boot ]; then
  /bin/bash -c "$(cat /opt/usr/home/owner/.config/systemd/user/dock-q80-apps.sh)" dock-apps "$1" 9>&- &
  /bin/bash -c "$(cat /opt/usr/home/owner/.config/systemd/user/dock-q80-wake.sh)" dock-wake "$1" 9>&- &
fi

# The Q80 also exposes a pointer device with the same name. The key device
# advertises only EV_SYN and EV_KEY (bitmap 3). Event numbers can change.
for event in /sys/class/input/event*; do
  if [ "$(cat "$event/device/name")" = "Smart Control 2016" ] &&
     [ "$(cat "$event/device/capabilities/ev")" = 3 ]; then
    exec 3<"/dev/input/${event##*/}" || exit 1
    break
  fi
done
[ -e "/proc/$$/fd/3" ] || exit 1

# This TV uses 16-byte, little-endian, 32-bit Linux input_event records.
pressed=
while read -r s0 s1 us0 us1 type code value high < <(
  dd bs=16 count=1 <&3 9>&- 2>/dev/null | od -An -tu2
); do
  [ "$type" = 1 ] && [ "$code" = 63 ] || continue
  now=$(( (s0 + (s1 << 16)) * 1000 + (us0 + (us1 << 16)) / 1000 ))
  case "$value" in
    1) pressed=$now ;;
    2) pressed= ;;
    0)
      if [ -n "$pressed" ] && (( now >= pressed && now - pressed < 800 )); then
        # Let the TV finish showing its native Home overlay before raising Dock.
        sleep 0.45
        aul_test open_for_uid DockHome01.Launcher 5001 >/dev/null
      fi
      pressed= ;;
  esac
done

# Reopen input devices if the kernel replaced one during standby.
exit 1
