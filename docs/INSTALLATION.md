# Installation

All commands in this document assume a technically experienced operator.
`CONNECTOR_ADDRESS` is a placeholder, not a literal hostname.

## Preconditions

- Confirm exact model and firmware. Only Connector 2 / firmware 2.21.0 is
  documented as tested.
- Root SSH access must already work; see [SSH_ACCESS.md](SSH_ACCESS.md).
- Keep the device on a trusted LAN. Do not expose SSH or RAOP externally.
- Build and inspect `artifacts/shairport-sync` per [BUILD.md](BUILD.md).
- Ensure sufficient writable storage and arrange off-device backup storage.
- Obtain explicit approval before Connector writes, process stops or reboot.

## Read-only preflight

```sh
uname -a
cat /proc/asound/cards
cat /proc/asound/pcm
ls -l /dev/snd
pidof master-process
pidof renderer
cat /proc/asound/card0/pcm0p/sub0/status
cat /proc/asound/card0/pcm0c/sub0/status
df -h / /opt /tmp 2>/dev/null
```

Expected: ARMv7; Connector card 0; analog playback/capture PCM 0; digital
playback PCM 1; both stock processes running. Stop if the sound card or stock
processes are absent. Do not try `S99master-process stop`.

On the workstation, verify the local binary and repository cleanliness:

```sh
file artifacts/shairport-sync
sha256sum artifacts/shairport-sync
git status --short
```

## Transfer

Old Dropbear may require legacy SCP mode:

```sh
scp -O -r Airfeld root@CONNECTOR_ADDRESS:/tmp/
ssh root@CONNECTOR_ADDRESS
cd /tmp/Airfeld
```

Review transferred files and their hashes before installation. The repository
contains no credentials or fixed device address.

## Installer behaviour

Run only after approval:

```sh
# STATE-CHANGING
sh scripts/install.sh
```

The script:

1. requires root and ARMv7;
2. checks commands, ALSA identity, `S99master-process`, and running stock
   processes;
3. requires executable `artifacts/shairport-sync` and checks ELF magic;
4. asks interactively for confirmation;
5. creates `/opt/airplay-backups/airplay-pre-install-YYYYMMDD-HHMMSS.tar`;
6. if an older `/etc/init.d/S99shairport-sync` exists, stops that Shairport
   service only;
7. installs files and permissions;
8. starts Shairport without rebooting or stopping the master process;
9. verifies a live PID two seconds later.

The TAR contains relative entries rooted at `/`: always
`etc/init.d/S99master-process`, plus an existing `opt/shairport-sync` and/or
`etc/init.d/S99shairport-sync`. A fresh install therefore backs up the stock
master init script for reference but never modifies it. Copy the archive off
device immediately.

## Resulting paths

| Path | Mode set by installer | Source |
|---|---:|---|
| `/opt/shairport-sync/shairport-sync` | `0755` | local `artifacts/` binary |
| `/opt/shairport-sync/shairport-sync.conf` | `0600` | `config/` |
| `/opt/shairport-sync/switch-audio` | `0755` | `scripts/` |
| `/etc/init.d/S99shairport-sync` | `0755` | `init/` |
| `/run/shairport-sync.pid` | runtime | init script |
| `/run/shairport-sync-resource.lock/` | runtime during ownership | switch script |
| syslog tag `shairport-switch` | runtime | switch script |

No firmware file, `S99master-process`, global ALSA configuration or network
configuration is intentionally changed.

## Verification and first audio test

```sh
# READ-ONLY
sh scripts/diagnose.sh
pid=$(cat /run/shairport-sync.pid) && kill -0 "$pid"
avahi-browse -rt _raop._tcp
logread | grep shairport-switch | tail -n 30
```

Confirm the receiver appears as `Raumfeld Connector AirPlay`. Start at low
amplifier and sender volume. Test idle-to-AirPlay, then Raumfeld-to-AirPlay,
pause, Raumfeld playback while the sender remains connected, and resume. Use
the matrix in [TESTING.md](TESTING.md).

## Reboot test

A reboot is not required for installation. Perform one only with explicit
approval and an off-device backup. After reboot, repeat the read-only baseline,
PID, Avahi and audio tests. The repository does not contain runlevel metadata,
so actual `S99` execution must be verified on the device.

## Updating an existing installation

Do not copy files directly over a running service. Preserve configuration and
existing backup archives off-device, stage the complete new repository, review
the diff, then run `install.sh`. It creates a new pre-install TAR and stops only
the prior Shairport init service. Test rollback with the prior package before
declaring the update complete.
