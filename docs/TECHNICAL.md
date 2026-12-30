# Technical notes

## Audio architecture

The tested Connector exposes card 0 with two PCM devices:

- `hw:0,0`: CS4271 analog playback and capture; used by this project.
- `hw:0,1`: AK4104 digital S/PDIF playback; not tested by this integration.

The firmware `renderer` normally holds both analog playback and capture and is
supervised by `master-process`. `/etc/asound.conf` references a Raumfeld UDS
PCM plugin, but `/tmp/udsplug/socket` did not exist on the tested system, so
that path was not usable as a mixing layer.

## Resource switching

Stopping `renderer` directly was deliberately avoided because its supervisor
behaviour was not sufficiently safe. Instead, `switch-audio` uses the
firmware's renderer D-Bus interface:

- `com.raumfeld.consumer.RevokeResources`
- `com.raumfeld.consumer.GrantResources` (no longer used; it blocks standby,
  see KI-001)

Before revocation it discovers the local renderer HTTP endpoint, validates its
`avtransport.xml`, sets `hardwared` to active, then invokes generic
`Stop`. This makes the Raumfeld app visibly stop the active source rather than
leaving it logically playing while inaudible. The endpoint port changes across
starts and must not be fixed in configuration.

The script waits for both `/proc/asound/card0/pcm0p/sub0/status` and
`pcm0c/sub0/status` to become `closed`. It then clears the firmware property
`hidden-mute`. Every failed takeover path removes the lock directory.

Shairport's playback hooks, rather than client connection state, govern the
switch. Thus a connected but paused AirPlay client does not monopolise ALSA.

## Init behaviour

`S99shairport-sync` starts Shairport after the firmware's normal services. It
maintains `/run/shairport-sync.pid` and releases renderer resources on stop.
It does not alter or stop `S99master-process`.

## Tested settings

- classic AirPlay 1 build of Shairport Sync 4.3.7
- external Avahi mDNS backend
- ALSA `hw:0,0`, 44100 Hz, `S32_LE`
- basic interpolation (chosen for the small ARM system)
- `active_state_timeout = 5.0`
- `session_timeout = 20`
- `default_airplay_volume = -18.0`, `volume_range_db = 30`

## Verified playback cases

- discovery and playback from AirPlay sources;
- initial playback after automatic standby;
- TuneIn/Raumfeld playback stopped by starting AirPlay;
- ALSA is free for the renderer after an AirPlay pause;
- Raumfeld playback starts while the AirPlay sender remains connected/paused;
- resuming AirPlay takes over again;
- both services work after init startup.

## Known limitations

- Tested on only one Connector 2 with firmware 2.21.0.
- Endpoint discovery maps the renderer's sockets to listening ports through
  `/proc` and validates the service description. It depends on the process name
  `renderer` and on that description.
- A rapid pause/resume once found the endpoint temporarily unavailable. The
  takeover fallback still completed and audio played; no retry mechanism was
  added to the verified version.
- Renderer/app volume responsiveness can be slow independently of AirPlay.
- OpenSSL 1.1.1w is obsolete and out of general upstream support. It was used
  for ABI/build compatibility, not as a security recommendation.
- AirPlay protocol behaviour and sender compatibility may change.

## Failed or rejected approaches

- Running `/etc/init.d/S99master-process stop` made the complete ALSA card
  disappear; starting it again did not restore the card. A full reboot restored
  the baseline. Do not repeat this for switching.
- The firmware UDS ALSA PCM route was not functional because its expected
  socket was absent.
- Hard-coding the renderer's UPnP TCP port is invalid because it is dynamic.
- Holding ALSA for an entire AirPlay connection prevented Raumfeld playback
  while the sender was connected but idle; playback hooks solved this.

## Device-derived knowledge

Names of firmware processes, D-Bus methods, paths and observable interfaces are
documented as interoperability findings. This repository includes none of the
firmware executables, libraries, configurations or extracted code.
