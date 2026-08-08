# Baseline checks and recovery

## Read-only baseline

Run these before installation. If the Connector card or normal firmware
processes are absent after an earlier experiment, restore the unmodified system
state before installing anything.

```sh
cat /proc/asound/cards
cat /proc/asound/pcm
ls -l /dev/snd
pidof master-process
pidof renderer
```

Expected on firmware 2.21.0: a Connector card, analog PCM 0 with playback and
capture, digital PCM 1 with playback, and both firmware processes running.

## Installer backups

The install and uninstall scripts create uncompressed TAR archives in
`/opt/airplay-backups`. BusyBox `tar` on the tested firmware did not provide
the expected gzip workflow. Copy backups off-device promptly.

Inspect without writing over the live filesystem:

```sh
tar tf /opt/airplay-backups/BACKUP_NAME.tar
mkdir -p /tmp/airplay-restore-inspect
cd /tmp/airplay-restore-inspect
tar xf /opt/airplay-backups/BACKUP_NAME.tar
```

## Normal rollback

Use `scripts/uninstall.sh`. It removes only the Shairport integration and does
not modify `S99master-process`. Reboot only if normal ALSA/renderer operation
does not recover, and only after preserving relevant backups and diagnostics.

## Important prohibition

Do not use `/etc/init.d/S99master-process stop` as a recovery or switching
method. It removed the sound card on the tested firmware until power-cycle or
reboot.
