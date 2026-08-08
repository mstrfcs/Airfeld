#!/bin/sh

echo "=== System ==="
uname -a
cat /proc/uptime

echo "=== ALSA cards and PCM devices ==="
cat /proc/asound/cards 2>/dev/null || true
cat /proc/asound/pcm 2>/dev/null || true
ls -l /dev/snd 2>/dev/null || true

echo "=== Analog playback ==="
cat /proc/asound/card0/pcm0p/sub0/status 2>/dev/null || true

echo "=== Analog capture ==="
cat /proc/asound/card0/pcm0c/sub0/status 2>/dev/null || true

echo "=== Relevant processes ==="
for process_name in master-process renderer shairport-sync; do
  printf '%s: ' "$process_name"
  pidof "$process_name" 2>/dev/null || echo "not running"
done

echo "=== Shairport PID and lock ==="
cat /run/shairport-sync.pid 2>/dev/null || echo "no PID file"
if [ -d /run/shairport-sync-resource.lock ]; then
  echo "resource lock present"
else
  echo "resource lock absent"
fi

echo "=== AirPlay service ==="
avahi-browse -rt _raop._tcp 2>/dev/null | grep 'Raumfeld Connector AirPlay' || true

echo "=== Recent switch log ==="
logread 2>/dev/null | grep shairport-switch | tail -n 20 || true
