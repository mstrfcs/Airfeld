# Known issues and open questions

Statuses: **Open**, **Monitoring**, **Unverified**. Severity describes impact,
not certainty.

## KI-001 — Central button / standby semantics

- **Status:** Cause confirmed on the device (2026-12-14, firmware 2.21.0); **fixed
  and verified** the same day with an iPhone as sender
- **Severity:** Medium; power-management regression
- **Reproduction:** After a reboot and before any AirPlay session, the button
  should work. Play and end one AirPlay session, then press the button: LEDs
  turn off but `/proc/asound/card0` still exists and the renderer holds the PCM.
- **Mechanism:** On this hardware `hardwared` implements standby by unloading
  the `snd-soc-s800` sound driver. The unload fails while any process has a PCM
  open; `hardwared` ignores the failure and reports standby anyway.
  1. `release` sent `GrantResources` directly to the renderer. The renderer
     opened and kept the PCM, while `hardwared` believed nobody owned it and so
     never revoked it before standby.
  2. During AirPlay `hardwared` considers the device idle. Its standby timer
     (default 300 s) changes the state to standby during playback, so the next
     button press wakes the device instead of putting it to sleep.
  3. A button press during AirPlay could not stop Shairport.
- **Fix:** `release` no longer grants. `switch-audio watch` refreshes the timer
  during playback, turns a button press into end of playback plus driver unload,
  and provides automatic standby 300 s after AirPlay.
- **Lessons:** `hardwared` accepts only numeric power states (`2`, not
  `"active"`). Revoking the renderer within about 1.5 s of wake-up or of a
  `Stop` makes the firmware hand the PCM back to it, hence `settle_renderer`.
  BusyBox `sleep` takes whole seconds only; use `usleep`.
- **Not a fault:** AirPlay stays discoverable in standby. Stock standby powers
  down audio only; network services keep running.
- **Device evidence:** `PowerState` was 1 (standby) while the renderer held both
  analog PCMs in state `RUNNING` and `snd_soc_s800` was loaded. Syslog repeats
  `ResourceLock: Renderer keeps resource it does not even own!`. The kernel log
  shows no driver reload since 2026-09-30, so no real standby since then.
- **Evidence limits:** The mechanism was read from a `2.12-snapshot-7` image; the
  key functions were rechecked in the device's 2.21.0 binaries.
- **Resolution criteria:** The standby cases in [TESTING.md](TESTING.md) pass on
  the device.

## KI-002 — Rapid pause/resume endpoint gap

- **Status:** Open
- **Severity:** Low to medium
- **Reproduction:** Rapidly alternate pause/resume while collecting
  `shairport-switch` logs and PCM status.
- **Known:** One recorded run temporarily could not use the renderer endpoint;
  takeover fallback continued and audio still worked. No raw log is retained.
- **Possible cause:** Dynamic UPnP endpoint temporarily unavailable during a
  renderer transition.
- **Diagnosis plan:** Capture endpoint publisher logs, listening ports and hook
  timestamps; quantify frequency before changing code.
- **Workaround:** Pause briefly and retry playback; if stuck, use Shairport-only
  stop/restart after approval.
- **Resolution criteria:** Reproducible failure plus bounded retry/backoff tested
  without delaying normal acquisition or masking genuine failures.

## KI-003 — Delayed volume response

- **Status:** Monitoring
- **Severity:** Low
- **Reproduction:** Change volume repeatedly in Raumfeld playback and AirPlay,
  measuring command-to-output latency separately.
- **Known:** Raumfeld/app responsiveness was subjectively slow; no measured data.
- **Possible cause:** Stock app/renderer latency or AirPlay mapping; unconfirmed.
- **Diagnosis plan:** Correlate sender/app events, hardwared state and measured
  output. Avoid attributing stock behaviour to Shairport without A/B evidence.
- **Workaround:** Allow time between adjustments; begin at safe amplifier level.
- **Resolution criteria:** Measurements isolate the layer and demonstrate a fix.

## KI-004 — Narrow hardware/firmware coverage

- **Status:** Open
- **Severity:** High for unsupported targets
- **Reproduction:** N/A.
- **Known:** Only Connector 2 firmware 2.21.0 is recorded as tested.
- **Possible cause:** Device-specific ALSA, D-Bus, UPnP and init interfaces.
- **Diagnosis plan:** Read-only inventory and isolated build/test on each target.
- **Workaround:** Do not install unchanged elsewhere.
- **Resolution criteria:** Per-version test evidence and documented differences.

## KI-005 — Future sender compatibility

- **Status:** Unverified / ongoing risk
- **Severity:** Medium
- **Reproduction:** Test current sender OS releases against classic AirPlay 1.
- **Known:** The project uses Shairport Sync 4.3.7 classic AirPlay 1.
- **Possible cause:** Sender-side protocol or discovery changes.
- **Diagnosis plan:** Record sender version, discovery and protocol logs; compare
  with supported upstream Shairport releases without changing target blindly.
- **Workaround:** Retain a known-working sender or stock-only operation.
- **Resolution criteria:** Compatibility matrix or a safely backportable update.

## KI-007 — AirPlay start delay

- **Status:** Fixed; about 1 to 2 s by ear with an iPhone (2026-12-14)
- **Cause:** The hook read the whole syslog (about 6 s) and then probed up to 80
  ports to find the renderer before audio could start (12 to 17 s measured).
- **Fix:** Renderer ports are found via `/proc`. Measured hook time: about 1.2 s
  when awake, 3.6 s from standby. AirPlay 1 itself buffers about 2 s on top.

## KI-008 — Sender after the standby button

- **Status:** Pause verified with an iPhone; AirPlay-off standby installed
  2026-12-14, iPhone test pending
- **Pause:** Shairport is patched (`build/patches/`) to pass the sender's DACP ID
  and token to the hooks. `switch-audio` sends a DACP pause on a button press;
  the iPhone accepts it (HTTP 200) and ends its stream after 3 to 7 s.
- **Stuck iPhone:** When AirPlay stayed available during standby, the iPhone
  resumed after breaks of up to 6 minutes but got stuck after about 8 and 50
  minutes. It showed the receiver as selected and opened no connection.
  Restarting the iPhone or force-closing Apple Music freed it; reselecting the
  output and toggling Wi-Fi did not. The receiver was reachable from a PC. The
  cause inside iOS is unknown; a stale session is suspected.
- **Decision (user):** AirPlay is off during standby. The button or the Raumfeld
  app wakes the Connector, then the receiver is selected again. This applies to
  automatic standby as well.
- **Limits:** The watcher that does this starts with the first AirPlay playback
  after a boot; until then AirPlay stays available in standby. If the watcher
  dies during standby, run `/etc/init.d/S99shairport-sync start`.
- **Alternative:** `alternatives/` keeps AirPlay wake-up and re-announces the
  receiver after five minutes.

## KI-009 — Raumfeld app shows an interrupted stream as active

- **Status:** Open, deferred by the user
- When AirPlay interrupts a Raumfeld radio stream, audio switches correctly but
  the app keeps showing the stream as active. The log showed no successful `Stop`.

## KI-010 — AirPlay fails after several standby cycles

- **Status:** Cause confirmed and fix installed on the device (2027-01-02,
  firmware 2.21.0); a full standby and wake-up cycle with the fix is **not yet
  observed**
- **Severity:** High; no AirPlay until a reboot
- **Symptom:** Shairport exits with `Could not bind a UDP port` after AirPlay
  and standby have alternated several times without a reboot.
- **Mechanism:** Each playback needs three UDP ports from a range of ten
  (6001 to 6010). Shairport starts `switch-audio` with these sockets still open,
  and the watcher inherits them. The watcher stops Shairport in standby and
  starts it again on wake-up, which passes the old sockets on to the new
  process. Three more ports stay occupied per cycle, so after three cycles only
  one is left.
- **Fix:** `switch-audio` closes all inherited sockets when it starts. The same
  change is in `alternatives/`, where the watcher also restarts Shairport.
- **Device evidence:** At the failure, the watcher and a leftover
  `avahi-publish-s` of Shairport held ports 6001 to 6009. With the fix, after
  two playbacks, the watcher held no port and all ten were free. The inheritance
  was also reproduced on a PC; the three-cycle sequence is inferred. No raw log
  is retained.
- **Updating an installation:** Back up and replace
  `/opt/shairport-sync/switch-audio`, then reboot. A watcher that is already
  running keeps its ports until it ends.
- **Shell:** Closing descriptors above 9 this way works in the firmware's
  BusyBox `sh`, but not in `dash`.
- **Resolution criteria:** The repeated standby case in
  [TESTING.md](TESTING.md) passes on the device.

## KI-006 — Best-effort release failure

- **Status:** Obsolete; `release` no longer calls `GrantResources` (see KI-001).
