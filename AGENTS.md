# Agent guide

## Purpose and status

This repository is a binary-free technical reference for running Shairport
Sync 4.3.7 in classic AirPlay 1 mode on a Raumfeld Connector 2 while retaining
the stock Raumfeld renderer. It is not a turnkey installer. The integration
was documented as tested on one Connector 2 with firmware 2.21.0; the current
checkout contains no device logs, test reports, binaries or sysroot
that independently reproduce those tests.

Read [README.md](README.md), [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md),
[docs/KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md) and
[docs/RECOVERY.md](docs/RECOVERY.md) before changing anything.

For a cold start without access to earlier chats, also read
[docs/evidence/README.md](docs/evidence/README.md). It defines how a future
device baseline must be collected, anonymized and classified. An empty or
template-only evidence directory is not proof of a working device.

To help a device owner install Airfeld, follow
[docs/GUIDED_SETUP.md](docs/GUIDED_SETUP.md). Without working SSH access, stop
and see [docs/SSH_ACCESS.md](docs/SSH_ACCESS.md).

## Architecture in brief

The stock `master-process` supervises `renderer`. The renderer normally owns
the CS4271 analog playback/capture PCM at `hw:0,0`. Shairport runs for
RAOP discovery through external Avahi while the device is awake, is stopped in
standby (KI-008), and should open ALSA only during actual playback. Its hooks call `scripts/switch-audio`: acquire stops current renderer
playback over local UPnP, requests `RevokeResources` over D-Bus, waits for both
analog PCM directions to close, clears `hardwared`'s hidden mute and returns.
Release must not call `GrantResources`: an
unsolicited grant blocks standby (KI-001). `switch-audio watch` runs from
the first playback on and handles standby and wake-up. The AK4104 `hw:0,1` is S/PDIF and is outside
the tested path.

Key files:

- `config/shairport-sync.conf`: tested AirPlay/ALSA and hook settings.
- `scripts/switch-audio`: cooperative resource hand-off and rollback paths.
- `init/S99shairport-sync`: PID-managed service wrapper.
- `scripts/install.sh`, `uninstall.sh`, `diagnose.sh`: device lifecycle tools.
- `build/build-armv7.sh`: reference cross-build; requires user-supplied sources
  and a lawful glibc-2.23-compatible ARM hard-float sysroot.
- `docs/FILE_REFERENCE.md`: complete per-file operational reference.

## Non-negotiable safety rules

- Never flash or update firmware as part of this project.
- Never run `/etc/init.d/S99master-process stop`. On the documented test device
  this made the ALSA card disappear until a reboot.
- Never kill `renderer` without first understanding its supervisor and having
  explicit approval for a controlled experiment.
- Before any Connector write, process termination, init change or reboot,
  obtain explicit human approval and create a dated backup of affected files.
- Keep every change reversible. Preserve backups off-device.
- Use read-only diagnosis first. Do not expose SSH, RAOP or device services to
  the internet.
- Do not commit binaries, firmware-derived files, sysroots or build products.
  A binary may be considered only when provenance, applicable licenses,
  complete build process and cryptographic hash are documented.
- Read KI-001 before changing `switch-audio`; its timing and value formats were
  established on the device.

## Required preflight

On the repository:

```sh
git status --short --branch
git diff --check
sh -n build/build-armv7.sh init/S99shairport-sync scripts/*.sh
```

On the Connector, read-only:

```sh
cat /proc/asound/cards
cat /proc/asound/pcm
ls -l /dev/snd
pidof master-process
pidof renderer
cat /proc/asound/card0/pcm0p/sub0/status
cat /proc/asound/card0/pcm0c/sub0/status
```

Stop if card 0, `hw:0,0`, `master-process` or `renderer` is missing. See
[docs/INSTALLATION.md](docs/INSTALLATION.md).

## Build, test and documentation commands

```sh
# Syntax-only, non-invasive
sh -n build/build-armv7.sh init/S99shairport-sync scripts/*.sh

# Build: writes only under ignored work/; requires prepared inputs
SYSROOT="$PWD/work/sysroot" sh build/build-armv7.sh

# Device diagnosis: read-only, but output may contain host-specific data
sh scripts/diagnose.sh

# Link inventory
rg -n '\[[^]]+\]\([^)]*\)' --glob '*.md'
```

Build details are in [docs/BUILD.md](docs/BUILD.md), installation in
[docs/INSTALLATION.md](docs/INSTALLATION.md), operations in
[docs/OPERATIONS.md](docs/OPERATIONS.md), and tests in
[docs/TESTING.md](docs/TESTING.md).

## Current open problems

- KI-008: AirPlay-off standby awaits its iPhone test.
- KI-010: the UDP port fix awaits a repeated standby test on the device.
- KI-009: the Raumfeld app shows an interrupted stream as active.
- Rapid pause/resume has one documented endpoint-discovery gap and no retry.
- Raumfeld/app volume response may be delayed.
- Only Connector 2 firmware 2.21.0 is documented as tested.
- Future sender-side AirPlay changes may break compatibility.

Do not infer resolutions. Record evidence and update
[docs/KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md).
