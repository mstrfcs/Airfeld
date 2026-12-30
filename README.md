# Airfeld – AirPlay 1 on Raumfeld Connector 2

## Preface
I've had an old Raumfeld Connector 2 lying around unused for a while. While it was a great device back in the day, today it lacks when it comes to available streaming services. Specifically, Apple Music isn't available, neither is my preferred podcatcher, Pocket Casts. Also, Gen 2 doesn't support Bluetooth and only offers Chromecast as an alternative, which I don't find as convenient as AirPlay.

From toying around with an old Raspberry Pi, I knew that AirPlay through Shairport works on "not so powerful" hardware. I also knew that the Connector 2 runs on Linux and suspected it might be possible to install Shairport on it. What I didn't (and still don't) know is how to code. With the recent news about AI's abilities when it comes to finding its way into other people's computer systems, I figured it was worth a shot employing Codex to find a way to have Raumfeld run some variant of AirPlay.

This is the result of my endeavours. The implementation works mostly fine, with some kinks here and there that still need to be ironed out in future releases. Have fun!

> **This is a technical reference project, not a turnkey installer.**

This repository documents a working integration of Shairport Sync 4.3.7 as a
classic AirPlay 1 receiver on a Raumfeld Connector 2 while retaining the
original Raumfeld renderer. It is intended for technically experienced users
who can inspect shell scripts, cross-compile software and recover an embedded
Linux device.

The project is a tested proof of concept according to its retained technical
documentation, not a universally supported product. The current repository
does not contain raw historical test logs; statements
about physical-device verification are therefore clearly identified in the
detailed documents as recorded observations.

No Shairport Sync executable, third-party source, Raumfeld firmware file or
device-derived library is distributed here. You must obtain the upstream
sources and build the executable yourself. See [BUILDING.md](BUILDING.md).

Importantly, you'll also need SSH access to your Raumfeld device; see [SSH access](docs/SSH_ACCESS.md). I've only tested it on a Connector Gen 2. Other Raumfeld devices are untested, and the installer stops if it doesn't find the Connector's sound card.

Want an AI agent such as Claude to help? Point it to the [guided setup](docs/GUIDED_SETUP.md).

## Verified target

- Raumfeld Connector 2, TI AM33xx, ARMv7 hard-float
- Raumfeld firmware 2.21.0
- Linux 4.0.9, glibc 2.23, ALSA 1.1.2
- analog CS4271 playback/capture at `hw:0,0`
- digital AK4104 S/PDIF playback at `hw:0,1` (not used)
- firmware-provided Avahi, D-Bus, ALSA and glibc

The integration and playback sequence were verified on one physical Connector.
Compatibility with other firmware releases or Raumfeld models is unknown.

## Safety boundaries

This is an unofficial modification. It is not affiliated with, endorsed or
supported by Lautsprecher Teufel, Raumfeld or Apple. Product names and
trademarks belong to their owners and are used only to describe compatibility.
Use it at your own risk.

- Do not flash or update firmware as part of this procedure.
- **Never stop `/etc/init.d/S99master-process` to switch audio.** On the tested
  firmware this caused the ALSA card to disappear until a full reboot.
- Inspect every script and make an off-device copy of its backups first.
- Keep SSH and AirPlay on a trusted LAN; do not expose either to the internet.
- The service runs as root because it coordinates firmware D-Bus resources and
  direct ALSA access.
- A factory reset or firmware update may remove or invalidate the integration.

## Design

Shairport runs while the Connector is awake and opens `hw:0,0` only for active
playback. In standby it is stopped, so the receiver disappears until the button
or the Raumfeld app wakes the device. The hooks in
[`config/shairport-sync.conf`](config/shairport-sync.conf) invoke
[`scripts/switch-audio`](scripts/switch-audio):

1. Discover and validate the renderer's dynamic local UPnP endpoint.
2. Set `hardwared` to active and send a generic AVTransport `Stop`.
3. call the renderer's D-Bus `RevokeResources` method;
4. wait until analog playback and capture close;
5. clear the firmware's hidden mute and let Shairport open ALSA;
6. on pause or end, close ALSA; the renderer requests it again when needed.

The UPnP port is deliberately discovered at runtime. It must not be hard-coded.
See [docs/TECHNICAL.md](docs/TECHNICAL.md) for observations, failed approaches
and limitations.

## Build and stage

Build Shairport Sync as described in [BUILDING.md](BUILDING.md) and the detailed
[developer build guide](docs/BUILD.md), then create a
local, ignored staging directory:

```sh
mkdir -p artifacts
cp /path/to/built/shairport-sync artifacts/shairport-sync
chmod 755 artifacts/shairport-sync
```

The installer intentionally aborts if `artifacts/shairport-sync` is absent.

## Install

Before writing anything, perform the read-only baseline checks in
[docs/RECOVERY.md](docs/RECOVERY.md). Then copy the repository plus your local
binary to the Connector. Recent OpenSSH clients may need legacy SCP mode for
the old Dropbear server:

```sh
scp -O -r Airfeld root@CONNECTOR_ADDRESS:/tmp/
ssh root@CONNECTOR_ADDRESS
cd /tmp/Airfeld
sh scripts/install.sh
```

The installer checks the target, asks for confirmation, creates a timestamped
TAR backup under `/opt/airplay-backups`, installs under
`/opt/shairport-sync`, installs `/etc/init.d/S99shairport-sync`, and starts
only Shairport. It never stops `S99master-process` and does not reboot.

## Verify

```sh
cd /tmp/Airfeld
sh scripts/diagnose.sh
```

Then test:

1. Start a source in the Raumfeld app.
2. Start AirPlay; the previous source should visibly stop and AirPlay play.
3. Pause AirPlay without disconnecting.
4. Start a Raumfeld source; it should play.
5. Resume AirPlay; it should take over again.

Diagnostic output can contain host-specific information. Review it before
publishing. Runtime switch messages are available through
`logread | grep shairport-switch`.

## Configuration

The tested configuration uses `hw:0,0`, 44.1 kHz, `S32_LE`, basic
interpolation, external Avahi and a 30 dB software volume range. AirPlay at
approximately 50% was subjectively comparable to a Raumfeld stream at 80% on
the test setup. Recalibrate carefully for your amplifier and speakers.

## Uninstall

```sh
cd /tmp/Airfeld
sh scripts/uninstall.sh
```

The uninstaller asks for confirmation, backs up the installed integration,
stops only Shairport and removes its files and the resource lock. See [docs/RECOVERY.md](docs/RECOVERY.md).

## Scope and contribution

The repository preserves a tested proof of concept, not a supported appliance
distribution. Useful follow-on work includes reproducing the build with a
documented public glibc-2.23 sysroot, testing additional firmware versions,
and making endpoint discovery more resilient without changing the renderer's
supervision model.

The root MIT license applies only to this repository's original integration
scripts and documentation. It does not relicense any third-party project. The
patch in `build/patches/` remains under the upstream Shairport Sync license.
See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Credits

- Project owner, device testing: [mstrfcs](https://github.com/mstrfcs)
- First version (August 2026): written with Codex (OpenAI)
- December 2026 update: commit prepared by Claude (Anthropic)

## Documentation map

- [Guided setup with an AI agent](docs/GUIDED_SETUP.md)
- [SSH access](docs/SSH_ACCESS.md)
- [Agent and contributor rules](AGENTS.md)
- [Architecture and session diagrams](docs/ARCHITECTURE.md)
- [Development history and rejected paths](docs/DEVELOPMENT_HISTORY.md)
- [Detailed build guide](docs/BUILD.md)
- [Safe installation](docs/INSTALLATION.md)
- [Operations and diagnosis](docs/OPERATIONS.md)
- [Test matrix](docs/TESTING.md)
- [Recovery and complete rollback](docs/RECOVERY.md)
- [Known issues and open questions](docs/KNOWN_ISSUES.md)
- [Evidence baseline and collection rules](docs/evidence/README.md)
- [File reference](docs/FILE_REFERENCE.md)
- [Architecture decisions](docs/DECISIONS.md)
- [Third-party and redistribution boundaries](THIRD_PARTY_NOTICES.md)
