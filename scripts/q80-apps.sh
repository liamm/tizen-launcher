# Watch only apps explicitly opened from Dock. Read a single launcher-owned request.
state_dir=$1
exec 8>"$state_dir/apps.lock"
flock -n 8 || exit 0
request=/opt/usr/home/owner/apps_rw/DockHome01/data/q80-app-request
service=org.tizen.tv.litewebappservice.server
was=(busctl call "$service" /org/tizen/tv/litewebappservice/server "$service.interface")
focused() { aul_test get_status_for_uid "$1" 5001 | grep -q STATUS_FOCUS; }
source /opt/usr/home/owner/.config/systemd/user/dock-q80-youtube.sh
seen=
target=
while :; do
  youtube_check
  if [ -r "$request" ] && read -r stamp app store < "$request" &&
     [[ "$stamp" =~ ^[0-9]{13}$ && "$stamp" != "$seen" && "$app" =~ ^[A-Za-z0-9.-]+$ && "$store" =~ ^[A-Za-z0-9.-]+$ ]]; then
    seen=$stamp
    target=
    if (( $(date +%s) - stamp / 1000 < 30 )) && [ "$app" != clear ]; then
      target=$app
      store_id=$store
      deadline=$((SECONDS + 30))
      appeared=0
      gone=0
      if [ "$target" = DqEoaplKlw.bbchybrid ]; then
        # Samsung's web-app launcher hands the numeric iPlayer ID to its HbbTV host.
        "${was[@]}" launch_app sissssiiisiiiiiiiiii "" 0 3201601007670 "" DockHome01.Launcher "" 0 0 0 was_launch_app 0 0 0 1 0 0 0 0 0 0
      fi
    fi
  fi
  if [ -n "$target" ]; then
    if showing=$("${was[@]}" get_current_showing_app); then
      if [ "$showing" = "s \"$store_id\"" ] || focused "$target"; then
        appeared=1
        gone=0
      elif [ "$appeared" = 0 ]; then
        if (( SECONDS >= deadline )); then target=; fi
      elif focused DockHome01.Launcher; then
        target=
      elif [ "$showing" != 's ""' ]; then
        target=   # Another app took over.
      elif focused com.samsung.tv.csfs || focused org.tizen.tv-viewer || focused org.tizen.hbbtv; then
        gone=$((gone + 1))
        if [ "$gone" -ge 2 ]; then
          aul_test open_for_uid DockHome01.Launcher 5001 >/dev/null
          target=
        fi
      else
        gone=0
      fi
    fi
  fi
  sleep 1
done
