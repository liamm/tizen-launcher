#!/usr/bin/env bash
# EXPERIMENTAL: point the Home button at the dock, and make the dock the power-on app.
#
#   scripts/set-home.sh [TV_IP]
#
# How it is meant to work (smakosh.com/blog/replacing-samsung-tv-home-screen-with-ai):
#   The sdb shell is closed on retail firmware, but `0 appinstall tpk \`<cmd>\`.tpk` expands the
#   backticks on the TV, so vconftool can run that way. The Home button opens the app named in
#   db/appfw/home_appid; db/appfw/startup_appid is the power-on app.
#   home_appid is pointed at the tiny key app (DockHomeKy.Go), NOT at the dock: the TV relaunches
#   its home app with __NO_RAISE_WINDOW, and a paused dock would stay hidden. The key app launches
#   the dock normally and exits.
#
# STATUS on the QE55QEF1AUXXU: an encoded installer payload executed as uid 901.
# This script uses the older, unverified encoding and writes both Home and startup.
# See README.md for the live readings and the narrower Home-only experiment.
#
# SAFETY: a wrong home_appid leaves the Home button dead, and only a factory reset recovers.
# So this refuses to run unless backup/vconf.txt holds the current values, one per line:
#   db/appfw/home_appid=<value read from the TV>
#   db/appfw/startup_appid=<value read from the TV>
# (optionally also the first-screen key your firmware uses, e.g. db/menu_widget/first_screen/type).
# scripts/restore.sh writes those values back.
set -euo pipefail

TV_IP="${1:-${TV_IP:-10.0.100.105}}"
TV="$TV_IP:26101"
TOOLS="${TIZEN_TOOLS:-$HOME/.tizen-extension-platform/server/sdktools/data/tools}"
SDB="$TOOLS/sdb"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BK="$ROOT/backup/vconf.txt"

HOME_APP="DockHomeKy.Go"          # Home button -> key app -> dock
STARTUP_APP="DockHome01.Launcher" # power-on -> dock directly

vconf_set() { # key value   (fire and forget: the TV prints only "closed")
  "$SDB" -s "$TV" shell "0 appinstall tpk \`vconftool set -t string -f $1 $2\`.tpk" >/dev/null 2>&1 || true
}

[ -x "$SDB" ] || { echo "sdb not found under $TOOLS (set TIZEN_TOOLS)" >&2; exit 1; }

if ! [ -s "$BK" ] || ! grep -qE '^db/appfw/home_appid=.+' "$BK" || ! grep -qE '^db/appfw/startup_appid=.+' "$BK"; then
  cat >&2 <<EOF
Refusing: $BK must hold the TV's current values first, e.g.
  db/appfw/home_appid=<current value>
  db/appfw/startup_appid=<current value>
See README.md for the verified read path on this TV.
EOF
  exit 1
fi

"$SDB" connect "$TV" >/dev/null
"$SDB" devices | grep -q "^$TV_IP" || { echo "TV not visible to sdb" >&2; exit 1; }

echo "Backup found:"; sed 's/^/  /' "$BK"
echo "About to set on $TV_IP:"
echo "  db/appfw/home_appid    = $HOME_APP"
echo "  db/appfw/startup_appid = $STARTUP_APP"
read -r -p "Type yes to continue: " ans; [ "$ans" = "yes" ] || { echo "aborted"; exit 1; }

vconf_set db/appfw/home_appid "$HOME_APP"
vconf_set db/appfw/startup_appid "$STARTUP_APP"

cat <<EOF
Sent. The TV gives no feedback, so verify by hand: open Netflix, press Home, the dock should
appear. If Smart Hub still appears, the trick does not work on this firmware and nothing changed.
Undo with scripts/restore.sh.
EOF
