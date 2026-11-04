#!/usr/bin/env bash
# Stop Samsung's background advertising / analytics / assistant services on the TV.
#
#   scripts/debloat.sh [TV_IP]        default 10.0.100.105 (or export TV_IP)
#
# Preinstalled Samsung apps cannot be uninstalled (the TV answers error 132), so this only kills
# their processes. The TV starts them again on the next boot, and nothing on the TV itself can
# re-run this: the shell is closed and background web apps are suspended (no timers). So run it
# from this machine after the TV powers on, by hand or from a launchd/cron job that waits for
# the TV to answer on port 8001.
#
# Everything here is reversible by rebooting the TV.
set -uo pipefail

TV_IP="${1:-${TV_IP:-10.0.100.105}}"
TV="$TV_IP:26101"
TOOLS="${TIZEN_TOOLS:-$HOME/.tizen-extension-platform/server/sdktools/data/tools}"
SDB="$TOOLS/sdb"

# Edit to taste. Ids come from tizen.application.getAppsInfo() on a QE55QEF1AUXXU (Tizen 9.0).
KILL=(
  com.samsung.tv.coba.adagent            # ad agent
  com.samsung.tv.adagent-service         # ad agent service
  com.samsung.tizen.samsung-analytics    # usage analytics
  com.samsung.tv.acr                     # automatic content recognition (ad targeting)
  com.samsung.tv.bixbypromotion          # Bixby promotion
  com.samsung.tv.AICompanionUILauncher   # Samsung Vision AI Companion
  com.samsung.tv.ai-discovery-service    # AI discovery
  com.samsung.tv.spotlight-ss            # Smart Hub spotlight promos
  com.samsung.tv.content-tiles-provider  # Smart Hub recommendation tiles
)

[ -x "$SDB" ] || { echo "sdb not found under $TOOLS (set TIZEN_TOOLS)" >&2; exit 1; }
"$SDB" connect "$TV" >/dev/null
"$SDB" devices | grep -q "^$TV_IP" || { echo "TV not visible to sdb" >&2; exit 1; }

for id in "${KILL[@]}"; do
  # was_kill prints "app_id[...] kill completed" (or nothing useful) followed by a timing line
  out=$("$SDB" -s "$TV" shell 0 was_kill "$id" 2>&1 | tr -d '\r' | grep -v 'spend time' | head -1)
  printf '%-40s %s\n' "$id" "${out:-no response (not running, or not a killable app)}"
done
