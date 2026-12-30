# Connector evidence baseline

## Baseline state

**Collection status:** NOT TESTED

No Connector evidence has been collected for this baseline. This file is a
handoff template and must not be cited as proof of a functional installation.

## Session identity

| Field | Value | Status |
|---|---|---|
| Collection timestamp (UTC) | Not collected | NOT TESTED |
| Connector local time/timezone | Not collected | NOT TESTED |
| Model and firmware | Connector 2 / 2.21.0, from existing documentation only | UNKNOWN |
| Collector environment | Not recorded | NOT TESTED |
| Privacy review | No device output present | PASS |

## 1. Device-verified now

None.

## 2. Documented only

- The intended target is a Raumfeld Connector 2 with firmware 2.21.0.
- The documented analog path is CS4271 playback/capture at `hw:0,0`.
- `master-process` supervises the stock `renderer` according to retained
  documentation.
- Shairport Sync 4.3.7 is configured for classic AirPlay 1.

These statements have not been reverified in this baseline session.

## 3. Unresolved

- Current hardware, firmware, kernel, architecture and glibc.
- Current ALSA inventory, ownership and open handles.
- Current Raumfeld, Shairport and Avahi processes.
- Installed init scripts, files, configuration, hooks and hashes.
- Current D-Bus, UPnP and Avahi state.
- Free storage and mount options.
- Current standby, LED and button behaviour.
- Whether the installed system matches this repository.

## Findings

No findings yet. Populate this section only with links to same-session files in
`raw/` and corresponding entries in `MANIFEST.md`.

## Safety conclusion

No device-changing operation is justified by this template. A future operator
must perform the documented read-only preflight before drawing conclusions or
requesting approval for a change.
