#!/usr/bin/env bash
set -e
source "$(dirname "$0")/q80-youtube.sh"
youtube_data=$(mktemp -d)
trap 'rm -rf "$youtube_data"' EXIT
test_now=2000000000
test_hour=20
test_minute=00
test_active=1
test_running=true
test_closed=0
test_opened=0
date() { printf '%s %s %s\n' "$test_now" "$test_hour" "$test_minute"; }
focused() { [ "$test_active" = 1 ]; }
curl() {
  if [[ "$*" = *DELETE* ]]; then test_closed=$((test_closed + 1));
  else printf '{"running":%s}' "$test_running"; fi
}
aul_test() { test_opened=$((test_opened + 1)); }
for minute in 00 29; do ! youtube_restricted 09 "$minute"; done
youtube_restricted 08 29
! youtube_restricted 08 30
! youtube_restricted 18 59
youtube_restricted 19 00
youtube_check
[ "$test_closed" = 1 ] && [ "$test_opened" = 1 ]
printf '%s500\n' "$test_now" > "$youtube_data/q80-youtube-permit"
youtube_check
[ "$youtube_granted" = 1 ] && [ "$test_closed" = 1 ]
test_active=0
test_now=$((test_now + 4))
youtube_check
[ "$youtube_granted" = 0 ] && [ "$test_closed" = 2 ] && [ "$test_opened" = 1 ]
test_active=1
test_hour=09
test_now=$((test_now + 4))
youtube_check
[ "$test_closed" = 2 ]
test_hour=20
youtube_check
[ "$test_closed" = 3 ]
printf '%s000\n' "$test_now" > "$youtube_data/q80-youtube-permit"
test_active=0
youtube_check
[ "$youtube_granted" = 1 ]
test_now=$((test_now + 16))
youtube_check
[ "$youtube_granted" = 0 ]
echo 'PASS: cutoff, one-session override, return revocation, stale permit and failed-launch expiry'
