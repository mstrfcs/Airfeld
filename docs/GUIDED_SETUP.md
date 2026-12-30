# Guided setup with an AI agent

This is the end-to-end path for Claude or another coding agent helping a device
owner. It links to the detailed documents instead of replacing them. The path
as a whole has not been tested by a second person.

**Gate** means: explain what will change, then wait for the owner's explicit
approval. One approval covers one gate only.

## 1. Check that the project fits

Ask the owner for model, firmware version and whether SSH works.

- Only Connector 2 with firmware 2.21.0 is documented as tested. Stop on any
  other Raumfeld model: `install.sh` requires the Connector sound card, and
  mixers, drivers and services may differ.
- On another firmware version, explain that it is untested and let the owner
  decide.
- Without SSH access, stop and see [SSH_ACCESS.md](SSH_ACCESS.md).

## 2. Inspect the device (read-only)

Run the preflight in [INSTALLATION.md](INSTALLATION.md#read-only-preflight).
`install.sh` does not check these two commands, which `switch-audio` also needs:

```sh
command -v avahi-browse
ls -l /sbin/rmmod
```

Stop if the sound card, `master-process`, `renderer` or a command is missing.
The sound card is also absent in normal standby. Ask the owner to wake the
device, then check again.

## 3. Build Shairport Sync

Follow [BUILDING.md](../BUILDING.md) and [BUILD.md](BUILD.md). No ready-made
binary or fully reproducible build is available, so expect to adapt this step.

- The known working environment is Ubuntu 16.04 (GCC 5.4, glibc 2.23) in a
  container.
- Apply the patch in `build/patches/`. The build script does this itself.
- `libasound.so.2` for linking comes from the owner's device. **Gate** before
  copying it, and never publish it.
- Do not continue until every check under "Verify before deployment" passes.

## 4. Back up and install

1. **Gate:** copy the repository and binary to `/tmp` on the device.
2. **Gate:** run `sh scripts/install.sh`. It creates a backup, installs the
   files and starts Shairport. The owner should answer its prompt.
3. Copy the new archive from `/opt/airplay-backups` off the device.

## 5. Test

1. Run `sh scripts/diagnose.sh`.
2. Ask the owner to set a low volume, then test AirPlay, Raumfeld playback and
   switching between them.
3. Test the button during and after AirPlay as described in
   [TESTING.md](TESTING.md). AirPlay is off during standby by design.
4. **Gate:** reboot once and repeat the checks.

Compare problems with [KNOWN_ISSUES.md](KNOWN_ISSUES.md) before changing code.

## 6. Roll back

**Gate:** run `sh scripts/uninstall.sh`. For anything beyond that, follow
[RECOVERY.md](RECOVERY.md).

## Never

- Stop `/etc/init.d/S99master-process` or kill `renderer`.
- Flash or update firmware.
- Skip a gate because an earlier step was approved.
- Publish device output before removing addresses, hostnames and identifiers.
