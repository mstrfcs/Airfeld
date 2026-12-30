# Recovery and complete rollback

Use the least invasive step that restores stock operation. Every write,
process stop or reboot requires explicit approval and a preserved backup.

## Stop points

Stop and collect read-only evidence if any of these is true:

- `/proc/asound/cards` does not show the Connector card;
- `master-process` or `renderer` is absent;
- `/dev/snd` is incomplete;
- filesystem is full/read-only or UBIFS reports errors;
- backup contents or target paths are uncertain;
- repeated D-Bus/resource failures occur;
- the only proposed next step is stopping `S99master-process` or killing
  `renderer`.

Do not flash firmware and do not improvise a recursive restore over `/`.

## Read-only baseline

```sh
cat /proc/asound/cards
cat /proc/asound/pcm
ls -l /dev/snd
pidof master-process
pidof renderer
pidof shairport-sync
cat /proc/asound/card0/pcm0p/sub0/status 2>/dev/null
cat /proc/asound/card0/pcm0c/sub0/status 2>/dev/null
test -d /run/shairport-sync-resource.lock && echo lock-present || echo lock-absent
df -h / /opt /tmp 2>/dev/null
logread | tail -n 100
```

## Disable or remove Shairport

For a temporary approved disable, stop **only** its init script:

```sh
# STATE-CHANGING
/etc/init.d/S99shairport-sync stop
```

For complete removal, run the version-matched repository uninstaller:

```sh
# STATE-CHANGING, interactive, creates a backup first
sh scripts/uninstall.sh
```

It saves `/etc/init.d/S99master-process` for reference plus existing Shairport
paths, stops Shairport, removes `/etc/init.d/S99shairport-sync` and
`/opt/shairport-sync` and removes volatile PID/lock state.
It does not change `S99master-process`.

## Inspect backups safely

Archives are uncompressed TAR files under `/opt/airplay-backups`:

```sh
# READ-ONLY
ls -lh /opt/airplay-backups
tar tf /opt/airplay-backups/BACKUP_NAME.tar

# STATE-CHANGING only in /tmp; does not overwrite live files
mkdir -p /tmp/airplay-restore-inspect
cd /tmp/airplay-restore-inspect
tar xf /opt/airplay-backups/BACKUP_NAME.tar
```

Copy the selected archive off-device and verify its contents before restoration.
The normal rollback is `uninstall.sh`; manual restore is exceptional. If a
specific prior Shairport file must be restored, copy only that inspected file,
preserve mode/ownership, and record before/after hashes. The installer never
modifies the master init script, so it normally needs no restoration.

## Blocked ALSA resources

Determine ownership from PCM status and PIDs/logs. Do not kill the owner. If
Shairport is alive and the lock is present after playback ended, an approved
Shairport-only stop invokes release. Re-check PCM state and renderer playback.
If the PCM stays blocked, stop and retain evidence; do not escalate
to terminating firmware processes.

## Missing sound card after a problematic intervention

The recorded recovery after stopping `S99master-process` was a full reboot;
starting the script again did not restore ALSA. First preserve logs and verify
the missing-card condition. Then, with explicit approval, perform one controlled
reboot or power cycle. After boot, run the full baseline before starting
Shairport. If the card remains missing, stop; this repository has no safe
firmware repair procedure.

## Continue as a stock Raumfeld device

Remove or disable Shairport only, confirm the resource lock is absent, and test
stock playback. Leaving `S99master-process`, renderer, hardwared and stock ALSA
configuration untouched is the intended fallback. If stock playback works,
AirPlay can remain disabled indefinitely.

## Failed update

1. Do not rerun the installer repeatedly.
2. Preserve the newest pre-install TAR and logs off-device.
3. Stop only Shairport if running.
4. Compare installed files with both old and new packages.
5. Restore the complete prior Shairport set from its inspected backup or remove
   the integration.
6. Start only Shairport if restoration is internally consistent.
7. Verify stock playback first, then AirPlay.

If the previous binary, its hash or configuration is unavailable, prefer full
uninstall and stock-only operation over reconstructing an unknown mixed state.
