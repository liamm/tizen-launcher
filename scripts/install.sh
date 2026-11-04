#!/usr/bin/env bash
# Build, sign and install the Dock launcher, Heart Radio and the Home-key trampoline on a Samsung Tizen TV.
#
#   scripts/install.sh [TV_IP]        default 10.0.100.105 (or export TV_IP)
#
# Needs the Tizen tools shipped with the VS Code Tizen extension (tz + sdb), and an active
# security profile whose distributor certificate lists this TV's DUID
# (`tz security-profiles list`; the TV's DUID is in its developer-mode screen).
#
# Before installing anything it saves the TV's installed-app list to backup/.
# It does NOT touch the Home button or the power-on app: see scripts/set-home.sh for that.
set -euo pipefail

TV_IP="${1:-${TV_IP:-10.0.100.105}}"
TV="$TV_IP:26101"
TOOLS="${TIZEN_TOOLS:-$HOME/.tizen-extension-platform/server/sdktools/data/tools}"
TZ="$TOOLS/tizen-core/tz"
SDB="$TOOLS/sdb"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

[ -x "$TZ" ] && [ -x "$SDB" ] || { echo "Tizen tools not found under $TOOLS (set TIZEN_TOOLS)" >&2; exit 1; }

echo "== connecting to $TV"
"$SDB" connect "$TV" >/dev/null
"$SDB" devices | grep -q "^$TV_IP" || {
  echo "TV not visible to sdb. Is it on, in developer mode, with this machine as the Host PC IP?" >&2; exit 1; }

echo "== saving the installed-app list to backup/"
mkdir -p "$ROOT/backup"
catalog="$ROOT/backup/applist-$(date +%Y%m%d-%H%M%S).txt"
"$SDB" -s "$TV" shell 0 vd_applist > "$catalog" 2>&1

for app in heart launcher keyapp; do
  if [ "$app" = launcher ]; then
    "$SDB" -s "$TV" shell 0 vd_applist > "$ROOT/backup/applist-current.txt"
    python3 "$ROOT/scripts/settings-catalog.py" "$ROOT/backup/applist-current.txt" "$ROOT/launcher/settings-apps.js"
  fi
  echo "== building $app"
  cd "$ROOT/$app"
  rm -rf Debug
  "$TZ" build -w . >/dev/null
  "$TZ" pack -w . >/dev/null
  echo "== installing $app ($(du -h "Debug/$app.wgt" | cut -f1))"
  out=$("$TZ" install -w . -p "Debug/$app.wgt" -e "$TV" 2>&1) || { echo "$out" >&2; exit 1; }
  echo "$out" | grep -E 'install completed|failed' || true
done

echo "== launching the dock"
"$SDB" -s "$TV" shell 0 was_execute DockHome01.Launcher | grep -E 'launched|fail' || true

cat <<EOF
done.
  dock:      DockHome01.Launcher   relaunch: sdb -s $TV shell 0 was_execute DockHome01.Launcher
  home key:  DockHomeKy.Go         only used once db/appfw/home_appid points at it (scripts/set-home.sh)
EOF
