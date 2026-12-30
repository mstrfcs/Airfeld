# Alternative: keep AirPlay wake-up, re-announce after 5 minutes

`switch-audio.reannounce-after-5-min` replaces `scripts/switch-audio` if AirPlay
should be able to wake the Connector again. Status: tested on a PC only (mock
and emulated Shairport, 2026-12-14). Never installed on the Connector.

| | Installed (`scripts/switch-audio`) | This alternative |
|---|---|---|
| AirPlay during standby | Off; the receiver disappears | Stays available |
| Wake-up | Button or Raumfeld app | Also by AirPlay |
| After a short break | Select the receiver again | Play resumes |
| After 5 min in standby | No change | Shairport restarts once |

**Why the restart:** Without it, an iPhone got stuck twice after long breaks
(KI-008): it showed the receiver as selected but opened no connection. The idea
is that withdrawing and renewing the announcement makes it drop the old session.
Whether that works is unknown.

**To try it:** Back up the installed script and replace it while the Connector
is awake and no AirPlay is playing. Then play, press the button, wait at least
10 minutes and press play. If nothing happens, select the receiver again, then
try force-closing the music app.

It needs the patched Shairport from `build/patches/`. Adjust `REANNOUNCE_DELAY`
to change the five minutes.
