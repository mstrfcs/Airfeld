# Development history

## Evidence limitation

The development before the first public upload in August 2026 has no Git history.
The chronology below is reconstructed from the imported repository documents,
current scripts, retained version choices and explicitly recorded test claims.
It is not a commit-by-commit audit. No raw SSH transcript or device log is
present. Items labelled **recorded** should be preserved as historical claims,
not upgraded to independently reproducible evidence.

## Initial problem and investigation

The goal was classic AirPlay audio on the analog output of a Raumfeld Connector
2 without destroying its stock Raumfeld functionality. The documented target
was firmware 2.21.0, Linux 4.0.9 on TI AM33xx/ARMv7 hard-float, glibc 2.23,
ALSA 1.1.2 and roughly 236 MB RAM. The device had no compiler, `aplay` or
`ldd`, motivating external compilation.

Read-only inspection identified card 0 PCM 0 as CS4271 analog playback and
capture and PCM 1 as AK4104 S/PDIF playback. The stock `renderer`, supervised
by `master-process`, held the analog device. Avahi and D-Bus were present.
**Recorded.**

The firmware ALSA configuration referenced a Raumfeld PCM module and a UDS
socket, but `/tmp/udsplug/socket` did not exist. The apparent firmware mixing
route was therefore not a usable integration point. **Recorded.**

## Important failed experiment

An attempt to run `/etc/init.d/S99master-process stop` made the complete ALSA
sound card disappear. Starting the service again did not restore it; a full
reboot was required. This established the project's strongest operational
prohibition: do not stop the master process to switch audio. **Recorded in
multiple existing documents; no raw log retained.**

Directly killing `renderer` was also rejected because its supervisor reaction
was not sufficiently understood. Hard-coding the renderer's UPnP port was
rejected after observing that it changes. Holding ALSA for the whole lifetime
of an AirPlay connection was rejected because a connected but paused sender
prevented Raumfeld playback.

## Build direction

Shairport Sync was chosen as the receiver and version 4.3.7 was built for
classic AirPlay 1, avoiding AirPlay 2/NQPTP and unnecessary dependencies on a
small legacy target. Cross-compilation was selected because the Connector had
no compiler and because a glibc-2.23-compatible ARM hard-float ABI had to be
controlled externally.

The retained build recipe uses OpenSSL 1.1.1w, libconfig 1.7.3 and popt 1.19
statically, with ALSA and the glibc family dynamically supplied by firmware.
External Avahi avoids linking an mDNS library. An earlier binary reportedly
ran successfully, but the public repository deliberately excludes it and the
private sysroot for provenance and license reasons.

## Cooperative hand-off evolution

The solution evolved around documented firmware interfaces rather than process
termination:

1. Shairport initially remained visible but obtained audio only at playback.
2. Hooks were attached to actual playback begin/end rather than connection.
3. The renderer endpoint was discovered and validated dynamically.
4. `LeaveStandby` was added so AirPlay could wake a standby renderer path.
5. Generic AVTransport `Stop` was added so any active Raumfeld source stopped
   visibly in the app instead of apparently playing while inaudible.
6. Renderer resources were revoked/granted through D-Bus.
7. Both playback and capture closures were checked before Shairport opened ALSA.
8. Clearing `hardwared`'s hidden mute fixed a silent-output case.
9. Volume mapping was tuned to `-18.0` default and a 30 dB range.
10. In December 2026, `hardwared` wake-up replaced `LeaveStandby`, the grant on
    release was removed and a watcher was added for standby (KI-001, KI-008).
11. In January 2027, `switch-audio` began closing the sockets it inherits from
    Shairport, which had used up the UDP ports over several standbys (KI-010).

The documented test cycle included AirPlay playback, renderer playback,
TuneIn-to-AirPlay interruption, resource return on pause, playback after
standby, and restart behaviour.

## Packaging and licensing

An early package contained a prebuilt executable with static third-party
libraries. A conservative publication review removed that executable, hashes
and copied third-party license files. The current repository is source,
documentation and integration code only. Users must obtain exact upstream
sources and build locally. See [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md).

## Current state

The code represents a tested proof of concept according to retained project
documentation. Shell syntax is checkable; hardware claims need a Connector.
The present repository has no raw test artifacts or clean public-sysroot
reproduction. The standby fix is verified (KI-001); the iPhone test of AirPlay-off
standby (KI-008) and the rare pause/resume gap (KI-002) remain open.
