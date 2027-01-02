# Operations and diagnosis

Legend: **[R]** read-only, **[W]** state-changing, **[!]** potentially risky or
service-affecting. Obtain approval for every Connector state change.

## Normal service operations

```sh
# [R]
cat /run/shairport-sync.pid
pidof shairport-sync

# [W] Shairport only
/etc/init.d/S99shairport-sync start
/etc/init.d/S99shairport-sync stop
/etc/init.d/S99shairport-sync restart
```

Never substitute `/etc/init.d/S99master-process stop` and do not kill
`renderer`. Expected steady state: `master-process`, `renderer` and
`shairport-sync` run; the lock is absent while AirPlay is idle.

## Read-only diagnostic set

```sh
uname -a
cat /proc/asound/cards
cat /proc/asound/pcm
ls -l /dev/snd
pidof master-process
pidof renderer
pidof shairport-sync
cat /proc/asound/card0/pcm0p/sub0/status
cat /proc/asound/card0/pcm0c/sub0/status
test -d /run/shairport-sync-resource.lock && echo lock-present || echo lock-absent
avahi-browse -rt _raop._tcp
logread | grep shairport-switch | tail -n 50
netstat -lnt
df -h / /opt /tmp 2>/dev/null
```

`scripts/diagnose.sh` groups the main checks. Its output may reveal hostnames,
addresses and runtime metadata; sanitize before sharing.

## Interpretation

| Observation | Meaning / next safe check |
|---|---|
| Card 0 missing, `PowerState` 0 or 1 | Normal standby; the sound driver is unloaded. |
| Card 0 missing, `PowerState` 2 | Stop. Do not install or restart master-process blindly; see recovery. |
| Renderer owns playback/capture while idle | Normal shortly after Raumfeld playback. If it persists after AirPlay, standby is blocked; see KI-001. |
| Shairport owns playback during active audio | Expected after successful acquire. |
| Lock present while idle | Possible interrupted release; inspect PIDs and logs before any change. |
| `could not revoke` | D-Bus renderer interface failed; acquire removed the lock. |
| `timeout waiting for renderer` | PCM remained open; script attempted rollback. Inspect PCM status and renderer. |
| `could not clear hidden mute` | hardwared operation/verification failed; rollback attempted. |
| No `stopped active renderer playback` although Raumfeld was playing | The UPnP `Stop` failed or no endpoint was found. This is not logged separately; takeover continues. See KI-009. |
| `standby incomplete` | The sound driver could not be unloaded; check which process still has a PCM open. |
| `Could not bind a UDP port`, Shairport exits | Ports 6001 to 6010 are occupied by inherited sockets; see KI-010. |
| PID file exists but PID is dead | Stale PID; use the Shairport init script only after approval. |
| RAOP absent, process alive | Check Avahi and Shairport syslog/config; avoid restarting stock services. |

## D-Bus, UPnP and Avahi

The following calls may be read-only, but firmware D-Bus introspection support
is not guaranteed:

```sh
# [R]
dbus-send --system --type=method_call --print-reply \
  --dest=org.freedesktop.DBus /org/freedesktop/DBus \
  org.freedesktop.DBus.ListNames

dbus-send --system --type=method_call --print-reply --reply-timeout=3000 \
  --dest=com.raumfeld.hardwared /com/raumfeld/hardwared \
  org.freedesktop.DBus.Properties.Get \
  string:com.raumfeld.hardwared string:HiddenMute

avahi-browse -rt _raop._tcp
```

For UPnP, derive candidates exactly as `switch-audio` does and fetch only the
service description. Do not send `Stop` or `LeaveStandby` during read-only
diagnosis. `curl http://DEVICE_LOCAL_ADDRESS:PORT/avtransport.xml` is read-only
but must use an endpoint observed locally, not a hard-coded port.

## Systematic fault isolation

1. Confirm card/devnodes and filesystem space.
2. Confirm stock process PIDs; stop if absent.
3. Confirm Shairport PID and PID-file consistency.
4. Compare playback/capture status with expected current owner.
5. Check lock state and chronological switch logs.
6. Check RAOP advertisement and Avahi process/service health.
7. Read hidden mute.
8. Reproduce only one transition while recording timestamps.
9. Apply state-changing recovery only after approval and backup.

## Safe support bundle

Create in `/tmp` only after approval because it writes a file; do not include
configuration, SSH material or full logs by default:

```sh
# [W] creates a temporary diagnostic text file
sh scripts/diagnose.sh > /tmp/airplay-diagnose.txt 2>&1
```

Review and remove addresses, hostnames, MACs and unrelated log lines before
copying it off-device. Do not bundle `/etc`, `/root`, firmware binaries or
`/opt/airplay-backups` wholesale.

## After power loss or failed reboot

Run the complete read-only baseline. If stock Raumfeld operation works but
Shairport does not, leave stock services untouched and inspect Shairport/Avahi.
If the card or stock processes are missing, stop experimentation and follow
[RECOVERY.md](RECOVERY.md). Do not repeatedly reboot or toggle the master
process without collecting evidence.
