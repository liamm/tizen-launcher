# Loaded by the existing Q80 app watcher. No separate daemon is needed.
youtube_data=/opt/usr/home/owner/apps_rw/DockHome01/data
youtube_seen=
youtube_granted=0
youtube_appeared=0
youtube_deadline=0
youtube_last_close=0

youtube_restricted() {
  local hour=$1 minute=$2
  (( 10#$hour * 60 + 10#$minute >= 1140 || 10#$hour * 60 + 10#$minute < 510 ))
}

youtube_check() {
  local now hour minute token= status active=0
  read -r now hour minute <<< "$(date '+%s %H %M')"
  if [ -r "$youtube_data/q80-youtube-permit" ]; then
    read -r token < "$youtube_data/q80-youtube-permit"
  fi
  if [[ "$token" =~ ^[0-9]{13}$ && "$token" != "$youtube_seen" ]]; then
    youtube_seen=$token
    # date reports whole seconds; Dock's timestamp includes milliseconds.
    if (( token < (now + 1) * 1000 && now * 1000 - token < 15000 )); then
      youtube_granted=1
      youtube_appeared=0
      youtube_deadline=$((now + 15))
    fi
  elif [ "$token" = 0 ]; then
    youtube_granted=0
  fi

  focused 9Ur5IzDKqV.TizenYouTube && active=1
  if (( youtube_granted )); then
    if (( active )); then
      youtube_appeared=1
    elif (( youtube_appeared || now >= youtube_deadline )); then
      youtube_granted=0
    fi
  fi
  youtube_restricted "$hour" "$minute" || return 0
  (( youtube_granted )) && return 0
  (( now - youtube_last_close >= 3 )) || return 0
  status=$(curl -s --max-time 2 http://127.0.0.1:8001/api/v2/applications/111299001912)
  if [[ "$status" =~ \"running\"[[:space:]]*:[[:space:]]*true ]]; then
    youtube_last_close=$now
    curl -s --max-time 2 -X DELETE http://127.0.0.1:8001/api/v2/applications/111299001912 >/dev/null
    if (( active )); then
      printf '%s\n' "$now" > "$youtube_data/q80-youtube-blocked"
      aul_test open_for_uid DockHome01.Launcher 5001 >/dev/null
    fi
  fi
}
