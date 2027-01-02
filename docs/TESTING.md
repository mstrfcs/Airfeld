# Test plan

## Rules and evidence

Automated checks may inspect repository files and shell syntax. Hardware tests
require an approved Connector change window, a dated backup, low amplifier
volume and a known rollback. Record firmware, binary SHA-256, timestamps,
sender OS/version, pre/post PCM status and relevant log lines.

Common reset between cases: pause/disconnect AirPlay, wait for the release
hook, confirm the lock is absent and renderer playback works. If resources do
not return, stop the matrix and use [RECOVERY.md](RECOVERY.md).

## Non-invasive automated tests

| Test | Command | Expected |
|---|---|---|
| Shell syntax | `sh -n build/build-armv7.sh init/S99shairport-sync scripts/*.sh` | Exit 0 |
| Whitespace | `git diff --check` | No errors |
| No tracked binary candidate | `find . -type f -not -path './.git/*' -exec file {} +` | Text only in repository |
| Configuration references | `rg -n '/opt/shairport-sync|hw:0,0|external-avahi'` | Paths/settings match docs |
| Secret scan | Use repository-approved scanner or targeted `rg` patterns | No credentials/private identifiers |

The build itself is state-changing on the workstation and requires prepared
inputs; see [BUILD.md](BUILD.md).

## Manual hardware matrix

| Case | Preconditions and steps | Expected result | Reset/notes |
|---|---|---|---|
| AirPlay discovery | Services running; browse `_raop._tcp` and inspect sender list | `Raumfeld Connector AirPlay` appears | Read-only |
| Start from Raumfeld idle | Renderer idle; start low-volume AirPlay | Acquire succeeds, analog audio heard, Shairport owns playback | Pause; ALSA is free for the renderer |
| Start from standby | Place device in observed standby; record LEDs/processes/ALSA; start AirPlay | `PowerState` becomes 2 and audio plays | This does not prove deep-standby semantics |
| Button after AirPlay | Play and end AirPlay, press button | LEDs off, `/proc/asound/card0` gone, `PowerState` 0 | Press again to wake; check Raumfeld playback |
| Button during AirPlay | Press button while AirPlay plays | Playback ends, then as above within about 15 s; LEDs may blink once | Receiver must reappear in the sender list |
| Repeated standby | Without a reboot, four times: play AirPlay, enter standby, wake up. Then play again and list the sockets of `switch-audio watch` | AirPlay plays every time; the watcher holds no UDP port from 6001 to 6010 | Covers KI-010 |
| Long AirPlay session | Play for more than 6 minutes | `PowerState` stays 2, LEDs stay on | Covers the 300 s standby timer |
| Raumfeld/TuneIn → AirPlay | Start any stock stream, then AirPlay | App-visible stock transport stops; AirPlay plays | Pause and restart stock source |
| AirPlay → Raumfeld | Play then pause AirPlay; start stock source without disconnecting sender | Stock source plays | Resume AirPlay and verify takeover |
| Pause/resume | Play, pause beyond active timeout, resume | Release then acquire; no stuck lock | Capture logs and PCM owner |
| Rapid pause/resume | Repeat transitions faster than normal | No silent/stuck state; endpoint messages recorded | Known rare gap; stop if ALSA ownership diverges |
| Session abort | Terminate sender/network session during playback | Release eventually runs; renderer usable | Exact timeout must be measured |
| Multiple senders | Connect sender A, attempt playback from B | Behaviour matches `allow_session_interruption=no`; no resource leak | Not previously evidenced; record precisely |
| Volume | Compare several sender settings at safe amplifier level | Smooth 30 dB mapping; no clipping | Subjective unless measured electrically |
| Mute | Enter firmware mute/standby state, start AirPlay | Hidden mute clears and audio is audible | Record pre/post `HiddenMute`; do not assume restoration |
| Reboot | Approved reboot after off-device backup | Stock stack and Shairport return; RAOP and both playback modes work | Run full baseline afterward |
| Shairport crash | In controlled window terminate only Shairport | Renderer resources can be recovered; init restart works | Risky; approve first, capture lock state |
| ALSA remains busy | Induce only in a safe test harness, not by killing renderer | Acquire times out and removes the lock | Never stop master-process |
| D-Bus failure | Prefer mock/static test; hardware injection only with recovery plan | Acquire aborts on revoke; release remains best effort | Not yet executed |
| Avahi failure | Prefer isolated test system; do not stop firmware Avahi casually | Audio service not advertised; Shairport failure mode logged | Restart method is firmware-specific/open |
| Full/read-only storage | Test installer in disposable filesystem/mock | Clear failure without partial unsafe install | Do not fill real UBIFS |
| Deinstallation | Run approved uninstaller after verifying backup space | Shairport files/init removed, resource lock absent | Re-run stock playback checks |
| Original-state recovery | Use inspected dated backup and documented plan | Original files restored with correct modes; stock operation works | Never blindly extract over `/` |

## Failure injection policy

Filesystem exhaustion, D-Bus outage, Avahi outage, process crash and stuck ALSA
should first be tested in a mock/container or disposable image. The physical
Connector has limited recovery tooling and no swap. A test is not authorized
merely because it appears in this matrix.

## Pass criteria

A release candidate passes only when syntax/static checks pass, required manual
cases have dated evidence, every transition returns the expected PCM owner,
stock playback still works after AirPlay and reboot, and uninstall/recovery are
demonstrated. Known issues must be recorded rather than waived silently.
