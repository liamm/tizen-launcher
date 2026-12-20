# Dock: an Apple TV style home screen for a Samsung Tizen TV

Dock is a Tizen web app that shows one row of large tiles: telly, BBC iPlayer, Netflix,
YouTube, Prime Video, Disney+, the model-specific console input, and Samsung TV Plus. Samsung's Apps screen is in the top toolbar. Left and
Right pick a tile, OK opens it. The app is installed and working on the 55" QE55QEF1AUXXU at
10.0.100.106.

This README covers how to install, remove and extend Dock, and what was learned about the TV
while building it. It is written for whoever maintains this folder next, including a future
session of the assistant that built it.

## Status

The 55-inch TV moved to `10.0.100.106` on 20 December 2026. Historical examples
below may still show its previous `.105` address. Its offered Tizen 9 → 10
firmware upgrade has not been installed or compatibility-tested in this session.

Dock works as an app. The Home setting now points at Dock’s key app. On this TV the developer
connection **can** run commands as the SDK user through the package installer. We verified it
by reading the live Home settings on 4 November 2026. Pressing the physical Home button from Netflix opened Dock after we assigned both the Home setting and the native main operation. See [Redirect the Home button](#redirect-the-home-button).

What was verified on the TV, over the Chrome remote debugger:

- All nine tiles share one row, with the console immediately after telly. Up opens the toolbar at Settings, alongside All apps and Art Mode. Press Up again from any toolbar icon to reveal Samsung Smart Hub. Down or Back returns to the previous toolbar icon.
- Left and Right move focus across the tiles and wrap around.
- OK on the Netflix tile starts Netflix within 2 seconds (the TV's REST API reported it
  running and visible).
- Relaunching Dock afterwards resumes the same page with its focus intact. The physical Home test is recorded below.
- On the QE49Q80TATXXU, the second tile shows Nintendo Switch and OK shows HDMI 4 full-screen inside Dock. Back returns to the tiles. The idle screensaver pauses while the Switch is on screen. The [Switch symbol](https://github.com/simple-icons/simple-icons/blob/11.15.0/icons/nintendoswitch.svg) is bundled with Dock.
- On the 55-inch TV’s PS5 tile, Down selects HDMI 3 to request a wake through HDMI Device Link. OK shows HDMI 3 full-screen inside Dock. Back returns to the tiles.

The screenshots in `screenshots/` were captured from the TV.

Navigation updates the selected tile immediately. The selected index is saved
after 400 ms of inactivity (or when Dock is hidden). The unused dynamic-background
mode retains a 200 ms delay, but the shared styling below keeps the backdrop fixed.
On all TVs, `simpleNavigation` keeps the background fixed and replaces tile
zoom/shadows with dimmed neighbouring tiles, a 6 px lift on the selected tile,
and a short rounded bar in its app colour. These focus changes have no animation.
The running-app dot remains below the selection pill. On 18 December 2026, the
user confirmed the final dimming/pill/lift design looked better and remained fast
on the Q80. Delaying the background alone had not noticeably helped. The latest launcher was also installed on the 55-inch TV on 20 December 2026;
the shared styling was subsequently enabled for the 55-inch as well. Console
inputs and other device-specific behaviour remain model-specific. The session updated telly to the
local `bc8743c` source build. Both package updates completed; Dock foreground
status was verified, but telly playback was not visually verified.

Running app tiles have a small dot underneath. Down on a running app reveals Close. Up or Back cancels. Dock reads the TV’s running status on launch, on return to Dock, and when refreshing the Settings list.

## YouTube hours on the Q80

YouTube is blocked from 19:00 (inclusive) until 08:30 (exclusive), using the TV's
local clock. Dock displays “YouTube is unavailable between 7pm and 8:30am.”
The existing Q80 app watcher also checks YouTube during these hours, closes it
if running without an override, and returns to Dock with the same message if
it was in the foreground. This covers playback crossing 19:00 and launches
outside Dock. The watcher checks once per loop; native calls can add a few seconds.

For the parent-only override, focus YouTube and press/release Down three times,
with no more than 1.5 seconds between presses. There is no on-screen hint or
unlock confirmation. Then press Enter. The override is for one viewing session:
returning to Dock, leaving YouTube after it appeared, or restarting the TV revokes
it. Down on the YouTube tile is reserved for this sequence; Settings can still
close the app. Other apps retain their existing Down-to-close behavior.

`launcher/youtube-policy.js` handles the Dock gate. `scripts/q80-youtube.sh` is
loaded by the existing Q80 app watcher, with a short-lived launch permit written
by Dock. Update the service files with `python3 scripts/q80-home.py enable-boot`
and fully restart the Q80 for the running watcher to pick up the change.
The 55-inch TV is not restricted by this implementation. This relies on the
TV's clock and service and is not a tamper-proof parental-control mechanism.

Checks: `node scripts/test-youtube-policy.cjs` and
`bash scripts/test-youtube-guard.sh`. Physical enforcement and override verification
are pending after deployment/restart.

## Art Mode

Choose the framed landscape icon for Art Mode. The same film starts after 60 idle seconds while Dock is in the foreground, including from Settings. Any arrow returns to the previous selection. The silent 3840×2160 film holds each photograph for ten seconds and dissolves into the next over 1.25 seconds. The last photograph dissolves back into the first. The film is bundled, so Art Mode works offline.

To rebuild the film after changing the photographs in `images/`, run `python3 scripts/build-art-film.py` with FFmpeg installed, then rebuild and install Dock. The script scales and center-crops each photograph to 16:9 without stretching it.

### 4K video playback test

The [12-second sample](samples/namib-4k.mp4) is a silent pan across Vicartb’s [Sossusvlei Dunes Namib photograph](https://commons.wikimedia.org/wiki/File:Sossusvlei_Dunes_Namib.jpg) (CC0). The 5184×3888 original was scaled proportionally and cropped to 3840×2160. FFmpeg encoded H.264 High, level 5.1, 24 fps, with the MP4 index at the front.

Dock streamed it from a temporary HTTP server on the home LAN using Samsung AVPlay. Both runs reported a 3840×2160 track and reached the end without a player error or a second buffering event. From opening the URL, preparation took 1.93 and 1.44 seconds; the first positive playback-time callback arrived at 2.96 and 2.45 seconds. The owner confirmed smooth full-screen playback.

## Tile artwork

The BBC iPlayer, Netflix and Disney+ tiles use the selected Wikimedia wordmarks: [BBC iPlayer (2021)](https://en.wikipedia.org/wiki/File:BBC_iPlayer_logo_%282021%29.svg), [Logonetflix.png](https://commons.wikimedia.org/wiki/File:Logonetflix.png), and [Disney+](https://commons.wikimedia.org/wiki/File:Disney%2B_logo.svg). The two SVGs are bundled as transparent PNGs. [YouTube](https://apps.apple.com/gb/app/id544007664) and [Prime Video](https://apps.apple.com/gb/app/id545519333) use their publishers’ UK App Store artwork. The Samsung TV Plus card uses the [Samsung wordmark](https://commons.wikimedia.org/wiki/File:Samsung_wordmark.svg). The PS5 wordmark comes from [Sony’s trademark page](https://www.playstation.com/en-us/legal/copyright-and-trademark-notice/). Images are bundled locally so opening Dock does not download artwork.

## Layout

| Path | What it is |
|---|---|
| `heart/` | Heart Radio. Opens the Heart UK live stream on a pink screen with the [station wordmark](https://www.heart.co.uk/assets_v4r/dist/combined/img/logos/network.png). Back stops playback and exits. |
| `launcher/` | The Dock web app: `config.xml`, `index.html`, `icon.png`. App id `DockHome01.Launcher`. |
| `keyapp/` | A 20 KB trampoline, app id `DockHomeKy.Go`. It launches Dock and exits. Only useful once the Home button points at it. |
| `scripts/install.sh` | Builds, signs, installs the three apps and launches Dock. Saves the installed-app list first. |
| `scripts/debloat.sh` | Tries to kill Samsung's advertising and assistant services. Currently a no-op on this TV; see below. |
| `scripts/restore.sh` | Uninstalls both apps and, if `backup/vconf.txt` exists, writes those values back. |
| `scripts/set-home.sh` | Experimental. Points the Home button at the key app and power-on at Dock. Refuses to run without a backup. |
| `backup/` | Installed-app list from before the first install. |
| `screenshots/` | `tv-launcher.png` (fresh start) and `tv-launcher-after-netflix.png` (after opening Netflix from the dock and returning). |

## Requirements

- The Tizen tools from the VS Code Tizen extension, found under
  `~/.tizen-extension-platform/server/sdktools/data/tools` (`tizen-core/tz` and `sdb`).
  Set `TIZEN_TOOLS` if they live elsewhere.
- An active security profile whose distributor certificate lists the TV's DUID. On this
  machine that is the profile `Tv1`. Check with `tz security-profiles list`.
- Developer mode on the TV, with this machine as the Host PC IP.

## Install

Run the install script with the TV's IP address:

```sh
scripts/install.sh 10.0.100.105
```

The script saves the TV's app list to `backup/`, builds and signs all three apps with the active
profile, installs them, and launches Dock. Rerun it after editing `launcher/index.html`.

To launch Dock by hand:

```sh
sdb -s 10.0.100.105:26101 shell 0 was_execute DockHome01.Launcher
```

## Change the dock

The tiles live in the `TILES` array near the top of the script in `launcher/index.html`.
Each entry has a `kind`:

- `app`: `target` is a Tizen app id, opened with `tizen.application.launch`.
- `hdmi`: `target` is the HDMI input Dock selects and displays full-screen.

On the 55-inch TV, BBC iPlayer opens directly through `tizen.application.launchAppControl`
to `org.tizen.hbbtv`, with `hbbtv` set to the installed BBC app's URL
(`https://www.live.bbctvapps.co.uk/tap/iplayer_@FHD`), `deeplink` set to `true`,
and `tizenid` set to `DqEoaplKlw.bbchybrid` so the host registers iPlayer's identity.
The URL and flag match Samsung's own HbbTV launcher. No separate
55-inch service, request-file polling, or background helper is needed. The
ordinary iPlayer app ID followed by hiding Dock was tested and opened SmartHub.
The earlier 55-inch helper and its startup service have been removed. The Q80
keeps its existing, separate launch path. The user confirmed the direct request
opens usable iPlayer. HbbTV explicitly launches Samsung SmartHub on its own path.
The standard Home assignments still point at Dock's key app.

Earlier native Home routing and focus-recovery experiments have been removed
from the 55-inch TV. `DockRoute1` is uninstalled, with no matching key/task rule
remaining in the app-context database. Installing a rule-free update alone did
not remove the old rule: cleanup required reinstalling the original rule-bearing
package and uninstalling it with `pkgcmd -u -n DockRoute1 --global`.

Dock no longer contains the four-second foreground recovery. Dock Key uses an
ordinary `tizen.application.launch` and exits; it sends no `dock_home` marker.
The background helper remains removed. These changes are installed on the
55-inch TV only. The Q80 has not been touched.

Reinstalling the key app resets the TV's Home/startup assignments. After the
latest install, both vconf assignments and the native main handler were restored
to `DockHomeKy.Go`, matching their values at the start of this investigation.
The pre-change context database is backed up under
`backup/QE55QEF1AUXXU/app-context-before-hbbtv-route.db`.

A subsequent SmartHub-ID alias experiment is active on the 55-inch TV. The AUL
alias API resolved both a fresh name and an existing app ID to Dock. A two-alias
chain followed only one hop, allowing the original app to remain accessible:

- `com.samsung.tv.csfs` → `DockHomeKy.Go`
- `DockAlias1.SmartHub` → original `com.samsung.tv.csfs`

No Samsung app files were moved, replaced, or re-signed. The mappings are in
`/opt/dbspace/user/5001/.appsvc.db`, not the global appsvc database. Repeated
native launches of the usual SmartHub ID opened Dock; the alternate name opened
the original SmartHub PID. The user verified that physical Back → Exit from
iPlayer returns to Dock without showing SmartHub. The updated toolbar widget is
installed and uses the alternate name, falling back to the usual SmartHub ID on
unconfigured TVs. The user confirmed that the updated Home icon opens the
original SmartHub and reported everything working. The initial cold-boot persistence check passed.

The aliases survived a user-confirmed full restart and Dock opened automatically.
The first post-reboot check exposed SmartHub returning to Dock after a delay.
Cleanup removed the native override and focus recovery as described above; the
alias was temporarily disabled while investigating repeated Dock reloads, then
re-enabled after simplifying Dock Key. A native status check confirmed original
SmartHub retained focus after 15 seconds. The user subsequently reported the physical checks were mainly working, with
one remaining issue: pressing Home from iPlayer shows Dock, then visibly reloads
it about one second later. This is not a continuous reload loop. Duplicate launch
requests are a possible cause, not yet confirmed. No further TV changes were
made after this report. A further cold restart after cleanup is also untested.
Rollback source and signed packages are saved under
`backup/QE55QEF1AUXXU/before-alias-cleanup/`.

Use `python3 scripts/smarthub-alias.py status` to inspect the two mappings, or
`python3 scripts/smarthub-alias.py restore` to remove only these exact mappings.
Restore removes the normal-ID redirect first. This does not alter Home's existing
key-app assignment or native Home handler. The global appsvc DB was backed
up before testing; the relevant user DB was captured afterwards, with a separate
locally reconstructed baseline removing only these two added aliases. Neither
snapshot should be copied wholesale over the live database. The restore/apply
cycle was subsequently verified, recording an actual clean alias baseline in
`backup/QE55QEF1AUXXU/smarthub-alias-before.json` before reapplying the redirect.

The app ids on this TV, taken from `tizen.application.getAppsInfo()`:

| Tile | App id |
|---|---|
| telly | `XtrmIPTV01.XtreamIPTV` |
| BBC iPlayer | `DqEoaplKlw.bbchybrid` |
| Netflix | `org.tizen.netflix-app` |
| YouTube | `9Ur5IzDKqV.TizenYouTube` |
| Prime Video | `org.tizen.primevideo` |
| Samsung TV Plus | `HEPsqFNie0.tvplusstandalone` |
| Disney+ | `MCmYXNxgcu.DisneyPlus` |
| All apps | `org.volt.apps` |

Other ids worth knowing: ITVX `OEvCiupaFR.ITVHub`, Channel 4 `OCaxbgg9v6.chfourctv`,
My5 `EkzyZtmneG.My5`, Apple TV `com.samsung.tv.ariavideo`, Jellyfin `rTn6ClEurC.Jellyfin`,
Spotify `rJeHak5zRg.Spotify`.

The TV runs Chromium 120, so modern CSS works. Keep the page at 1920x1080 and leave the
`viewport` meta tag alone.

## Remove

The legacy script below is not a complete rollback for the current 55-inch setup.
Restore the SmartHub aliases, Home/native handler and startup assignment before
uninstalling Dock Key; the general restore script still needs updating to handle
all of these steps.

```sh
scripts/restore.sh 10.0.100.105
```

The script uninstalls Dock, the key app and the leftover probe app `VconfShow1` if present.
If `backup/vconf.txt` exists, it also sends those values back to the TV first. Nothing else
needs restoring: no Samsung app was removed. The Home-only test has its own backup and restore command above.

## Debloat

`scripts/debloat.sh` sends `was_kill` to a list of Samsung ad, analytics and assistant
services. On this TV the command does nothing to them: `was_kill` only stops web apps, and
the services in the list are native. The one web app in the list, Samsung Vision AI Companion,
was not running. The script stays as the place to put a working method, and the list of ids
is at the top of the file.

A live test through the installer command path found 271,480 kB of available memory
and negligible recent memory stalls. The running adagent daemon had 7,652 kB RSS.
Its process belonged to `owner`, and the SDK account received `Access denied` when
requesting a temporary systemd stop. A separate app-manager request to terminate AI
discovery timed out. No sustained RAM saving was established and no startup job was
installed. The [source article](https://smakosh.com/blog/replacing-samsung-tv-home-screen-with-ai)
describes stopping processes again after power-on.

## Home on the 49-inch Q80

The latest Dock and Dock Key were installed on the Q80 on 7 November 2026.
Its Tizen 5.5 build (`T-NKMDEUC-REL-202607031800`) supports the same two SmartHub
aliases. Unlike the 55-inch firmware, it lacks the AUL alias setter: the Q80 path
updates only the two controlled rows in the user appsvc database, then calls
`aul_test reload`. A temporary alias probe was removed after testing. Native
launches verified the normal SmartHub ID opens Dock and `DockAlias1.SmartHub`
opens Samsung's original process. The updated toolbar uses that alias on either
TV, falling back to the original ID when the alias is unavailable.

Manage only the Q80 mappings with:

```sh
python3 scripts/smarthub-alias.py status --tv q80
python3 scripts/smarthub-alias.py restore --tv q80
python3 scripts/smarthub-alias.py apply --tv q80
```

The baseline and existing service scripts are saved under
`backup/QE49Q80TATXXU/`. The user verified that original SmartHub stays visible and both Home and
Back → Exit from iPlayer return to Dock. Reboot persistence for this rollout
is still unverified. The Q80's existing Home listener, startup/wake
service and app-exit helper remain active; iPlayer keeps its existing Q80 launch
path. This rollout does not yet establish helper-free operation on this model.
The 55-inch TV was not changed during this deployment.


On the QE49Q80TATXXU at `10.0.100.222`, a short press of Home on the paired Smart Control opens Dock. Samsung can briefly show its bottom menu first. A listener running on the TV watches for release of the Home key, ignores long presses and asks the TV to bring Dock forward. The original Smart Hub assignment stays in place. We verified the physical button from Heart Radio.

Dock starts automatically on a cold boot of this Q80. The TV’s own user service manager launches Dock once after the TV services are ready and starts the Home listener. A TV-side watcher also opens Dock when the panel returns from ordinary standby. We verified both a cold restart and a short Power off/on from Heart Radio, as well as a physical Home press. The Mac can be off.

The Q80’s TV Plus tile opens the native TV viewer. Its iPlayer tile asks Samsung’s web app service to launch store ID `3201601007670` in the HbbTV host. The TV-side helper follows apps opened from Dock and brings Dock forward when an app exits to Samsung’s interface. Back → Exit in YouTube was verified on the physical TV. Intentional launches of TV Plus and Smart Hub clear the pending return.

The installed service is `dock-q80-home.service` in the TV owner’s user service directory, linked from `delayed.target.wants`. For maintenance from this project, run `python3 scripts/q80-home.py status`. Use `enable-boot` to reinstall or `disable-boot` to disable it, then cold-restart the TV to apply the change. The original Smart Hub manifest and routing database are saved locally under `backup/QE49Q80TATXXU/`.

## Redirect the Home button

On the QE55QEF1AUXXU, firmware build `T-RSLFDEUC-0090-REL-202608061939`, the installer
executed a read-only probe as `uid=901(sdk)`. Live `vconftool get` results:

    db/appfw/home_appid, value = com.samsung.tv.csfs (String)
    db/appfw/startup_appid, value = com.samsung.tv.csfs (String)

The working SDB request had this shape (one argument after `shell`, constructed on the
computer so its shell cannot expand it):

    0 appinstall tpk probe.tpk`echo${IFS}<base64>|base64${IFS}-d|bash`.tpk

Here `<base64>` stands for the encoded read-only commands. Their output was redirected
to a temporary TCP listener on the computer. SDB printed only `closed` even when the
commands worked. This is the installer dispatch path documented by
[Bishop Fox](https://bishopfox.com/blog/samsung-tizen-os-version-through-9-0).

The direct key-app launch took Netflix out of the foreground and left Dock running.
We then saved the original Home value in `backup/home-key-original.txt`, set only
`db/appfw/home_appid` to `DockHomeKy.Go`, and verified it by a separate read.
Pressing Home from Netflix still opened Smart Hub. The TV mirrored the Home value into
startup on its own. Both values returned to Samsung Home after rollback. To inspect or undo the test from this Mac:

```sh
python3 scripts/home-key.py status
python3 scripts/home-key.py restore
```

Use `python3 scripts/home-key.py apply` to repeat the same Home-only change.
The helper checks the firmware and the backup before changing Home. The second trial used `apply-native`, which also backs up, sets and verifies the native main
operation with the built-in `aul_test` tool. The owner pressed Home once from Netflix and saw Dock’s row of tiles. Final readback
showed the native main operation, Home and startup all pointing at `DockHomeKy.Go`.
Power-on was not tested. The same restore command handles both trials. A
[Tizen 9 field report](https://github.com/nthnclrk/CleanFrame/blob/main/docs/agent-tv-setup-guide.md)
describes a separate native main-operation assignment on another model.

## Device findings

Facts established on the QE55QEF1AUXXU (model `25_RSL_QTV_IR`, Tizen 9.0, Chromium 120) on
4 November 2026:

- `sdb capability` reports `intershell_support:disabled`, `sdbd_rootperm:disabled`,
  `rootonoff_support:disabled`, `secure_protocol:enabled`, `cpu_arch:armv7`,
  `platform_version:9.0`. The interactive shell is disabled.
- Plain `sdb shell <cmd>` returned no output for `echo`, `id`, `ls /` and `vconftool`.
  An earlier installer probe also produced no readable output file. The later probe above
  confirmed command execution with an independent TCP output channel.
- `sdb pull` refuses every path tried, including `/home/owner/share/tmp/sdk_tools`.
- `was_kill` affects web apps only. Native services ignore it.
- Preinstalled apps answer error 132 to uninstall requests.
- `tz uninstall` needs `-p <package>.<project>` (for example `DockHome01.launcher`), the
  name the installer prints, not the bare package id.
- The remote debugger attaches only when `sdb shell 0 debug <appid>` launches the app
  itself. Kill the app first, then run `debug`; it prints a port to forward. On an app that is
  already running, the command prints nothing.
- `Page.captureScreenshot` over that debugger works on this firmware and returns a 1920x1080
  PNG.
- The REST API on port 8001 reports `visible:false` for sideloaded apps even while they are
  on screen, and knows store apps by their numeric id (Netflix is `3201907018807`).
- A web app launched through REST (`POST /api/v2/applications/<id>`) runs its scripts, so a
  page that posts results to a listener on this machine is a usable read channel from the
  TV. That is how the app list and `getSource()` above were obtained.
- Package ids must be exactly 10 characters; a 9-character id fails to install with
  `Load archive info fail`.
