# Architecture

## Evidence labels

- **Code-verified**: directly visible in this repository.
- **Device-verified (recorded)**: asserted by the existing documentation as
  observed on one physical Connector, but no raw log is stored here.
- **Assumption/open**: plausible or requested for investigation, not proven.

## Stock system and added component

The Connector 2 runs a vendor Linux stack. `master-process` supervises the
stock `renderer`; the repository intentionally does not interfere with that
supervision. The renderer normally owns the analog CS4271 playback and capture
endpoints. `hardwared` exposes device properties including the observed hidden
mute state. Avahi provides network service discovery. Shairport Sync is added
as a separate root process and advertises classic RAOP through Shairport's
external-Avahi backend. **Device-verified (recorded), except exact supervisor
internals, which remain proprietary and unexamined.**

ALSA topology:

| PCM | Hardware | Direction | Role |
|---|---|---|---|
| `hw:0,0` | CS4271 | playback + capture | Analog path used by renderer and Shairport |
| `hw:0,1` | AK4104 | playback | Digital S/PDIF; not used or tested here |

The firmware `/etc/asound.conf` reportedly references
`libasound_module_pcm_raumfeld.so`, but `/tmp/udsplug/socket` was absent during
investigation. That mixing/UDS route was therefore rejected. **Device-verified
(recorded).**

## Components and protocols

| Component | Interface used here | Responsibility |
|---|---|---|
| `master-process` | existence/running preflight only | Supervises stock services |
| `renderer` | UPnP AVTransport and D-Bus | Stock playback and ALSA resource ownership |
| `hardwared` | system D-Bus | Clears and verifies hidden mute |
| Avahi | external mDNS backend; `avahi-browse` diagnosis | Advertises/discovers `_raop._tcp` |
| Shairport Sync | config hooks and ALSA | RAOP receiver and active audio output |
| SysV-style init | `/etc/init.d/S99shairport-sync` | Starts/stops only Shairport |

## AirPlay session lifecycle

`config/shairport-sync.conf` sets the acquire hook before playback and release
hook after playback, with `wait_for_completion = "yes"`. A network connection
alone should therefore not own ALSA; actual playback state triggers hand-off.

### Raumfeld to Shairport

1. `mkdir /run/shairport-sync-resource.lock` atomically claims the transition.
   If it already exists, acquire returns success immediately. **Code-verified.**
2. `switch-audio` derives a local address with `hostname -i`.
3. It maps the renderer's sockets to listening ports through `/proc`. Each
   candidate is validated by
   fetching `/avtransport.xml` and finding `LeaveStandby`. No port is fixed.
4. `hardwared` is set to active over D-Bus, then a best-effort UPnP
   AVTransport `Stop` is sent.
   Failure is logged but does not block resource takeover.
5. D-Bus `com.raumfeld.consumer.RevokeResources` is mandatory. Failure removes
   the lock and aborts.
6. Both `/proc/asound/card0/pcm0p/sub0/status` and `pcm0c/sub0/status` must read
   `closed`. The loop tries 50 times with 0.1-second sleeps (about five seconds
   plus command overhead).
7. `hardwared.SetProperty("hidden-mute", "false")` is sent and verified through
   `Properties.Get(..., "HiddenMute")`, expecting `uint32 0`.
8. Hook success returns control to Shairport, which opens `hw:0,0`.

If PCM close or mute clearing fails, the lock is removed and acquire exits
non-zero. **All steps code-verified; successful sound
output is device-verified (recorded).**

### Shairport to Raumfeld

The release hook removes the lock. It deliberately does not call
`GrantResources`; the renderer requests the PCM through `hardwared` when
Raumfeld playback starts. The init script also calls release after stop or a
failed start.

## State diagram

```mermaid
stateDiagram-v2
    [*] --> RendererOwnsALSA: stock boot
    RendererOwnsALSA --> Acquiring: AirPlay playback hook
    Acquiring --> RendererOwnsALSA: lock busy (assumes owner handles transition)
    Acquiring --> RendererOwnsALSA: revoke / PCM / mute failure + rollback
    Acquiring --> ShairportOwnsALSA: Stop, RevokeResources, PCM closed, mute cleared
    ShairportOwnsALSA --> Releasing: pause / end / service stop
    Releasing --> RendererOwnsALSA: lock removal; renderer requests PCM on demand
    RendererOwnsALSA --> Acquiring: resume / new AirPlay playback
```

The lock-busy edge is code behaviour, not proof that resources are healthy.

## Session sequence

```mermaid
sequenceDiagram
    participant Sender as AirPlay sender
    participant S as Shairport Sync
    participant H as switch-audio
    participant U as renderer UPnP
    participant D as renderer D-Bus
    participant HW as hardwared D-Bus
    participant A as ALSA hw:0,0
    Sender->>S: Begin audio
    S->>H: acquire (synchronous hook)
    H->>H: mkdir lock; discover and validate endpoint
    H->>HW: SetProperty power-state=active
    H->>U: Stop (best effort)
    H->>D: RevokeResources
    D-->>A: renderer closes playback and capture
    loop Up to 50 checks
        H->>A: read playback/capture status
    end
    H->>HW: SetProperty hidden-mute=false
    H->>HW: Get HiddenMute
    H-->>S: success
    S->>A: open and play S32_LE / 44100 Hz
    Sender->>S: Pause, stop or session end
    S->>H: release
    H->>H: remove lock
```

## Boot, PID and logs

`S99shairport-sync start` launches the binary, writes
`/run/shairport-sync.pid`, waits one second and verifies the PID. It has no
explicit dependency check or readiness probe for Avahi/D-Bus. Naming it `S99`
is intended to run late in SysV startup, but the repository does not contain
the firmware runlevel links or boot logs. Autostart is therefore
**device-verified (recorded)**, not reproducible from this checkout alone.

The resource lock is a directory under `/run`; both PID and lock are volatile.
Logs use syslog tags from Shairport and `shairport-switch`, inspected through
`logread`.

## Pause, resume, disconnect, volume and mute

- Pause/end invokes release according to the Shairport hook semantics and
  configured five-second active-state timeout. Exact timing is not measured.
- Resume invokes acquire again. One rare rapid pause/resume endpoint gap is
  recorded; no retry exists.
- `allow_session_interruption = "no"` and `session_timeout = 20`; exact
  multi-sender behaviour has not been tested in repository evidence.
- Shairport applies `default_airplay_volume = -18.0` and a 30 dB range. A
  subjective comparison (AirPlay ~50%, Raumfeld ~80%) is recorded, not a
  calibrated acoustic measurement.
- Acquire explicitly clears hidden mute. Release does not restore its previous
  value; whether that is always correct requires further firmware-state study.

## Standby

`hardwared` enters standby by revoking audio from the owner it knows about and
unloading the sound driver. Shairport is unknown to it, so `switch-audio watch`
bridges the gap. It starts with the first AirPlay playback after a boot and then
keeps running.

- **Button during playback:** It sends a pause to the sender, waits up to 10 s
  for the stream to end, stops Shairport and unloads the sound driver.
- **Any standby:** Shairport is stopped, so the receiver disappears.
- **Any wake-up** (button or Raumfeld app): Shairport is started again.
- **After AirPlay:** It triggers automatic standby once the PCM has been unused
  for 300 s.

See KI-001 and KI-008 in [KNOWN_ISSUES.md](KNOWN_ISSUES.md) for mechanism and
evidence, and [alternatives/](../alternatives/README.md) for a version that keeps
AirPlay wake-up.
