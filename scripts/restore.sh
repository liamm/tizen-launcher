#!/usr/bin/env bash
# Put the TV back the way the scripts found it.
#
#   scripts/restore.sh [TV_IP]
#
#  1. If backup/vconf.txt exists, attempt to write its values back. This legacy
#     encoding and the restore writes have not been verified on the QE55QEF1AUXXU.
#  2. Uninstall the dock (DockHome01), the home-key app (DockHomeKy) and, if still present,
#     the VconfShow1 probe app used while investigating.
#
# Nothing else was ever touched: preinstalled Samsung apps cannot be removed (error 132), and
# whatever debloat.sh killed comes back on the next boot.
set -uo pipefail

TV_IP="${1:-${TV_IP:-10.0.100.105}}"
TV="$TV_IP:26101"
TOOLS="${TIZEN_TOOLS:-$HOME/.tizen-extension-platform/server/sdktools/data/tools}"
TZ="$TOOLS/tizen-core/tz"
SDB="$TOOLS/sdb"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BK="$ROOT/backup/vconf.txt"

[ -x "$TZ" ] && [ -x "$SDB" ] || { echo "Tizen tools not found under $TOOLS (set TIZEN_TOOLS)" >&2; exit 1; }
"$SDB" connect "$TV" >/dev/null
"$SDB" devices | grep -q "^$TV_IP" || { echo "TV not visible to sdb" >&2; exit 1; }

if [ -e "$ROOT/backup/home-key-original.txt" ]; then
  python3 "$ROOT/scripts/home-key.py" restore || exit 1
fi

if [ -s "$BK" ]; then
  echo "== restoring vconf values from $BK"
  while IFS='=' read -r key val; do
    [ -n "$key" ] && [ -n "$val" ] || continue
    case "$key" in \#*) continue;; esac
    echo "  $key = $val"
    "$SDB" -s "$TV" shell "0 appinstall tpk \`vconftool set -t string -f $key $val\`.tpk" >/dev/null 2>&1 || true
  done < "$BK"
  echo "  (the TV gives no feedback; check by pressing Home)"
else
  echo "== no backup/vconf.txt: no legacy startup settings to restore"
fi

echo "== uninstalling what install.sh added"
# tz wants <package>.<project name>, the form the installer itself prints
for pkg in DockHome01.launcher DockHomeKy.keyapp VconfShow1.vconfshow; do
  out=$("$TZ" uninstall -p "$pkg" -e "$TV" 2>&1)
  if echo "$out" | grep -q 'uninstall completed'; then echo "  removed      $pkg"
  else echo "  not present  $pkg"; fi
done
echo "done."
