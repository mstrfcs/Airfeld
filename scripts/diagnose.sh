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

echo "=== Power state (0 manual standby, 1 automatic standby, 2 active) ==="
dbus-send --system --type=method_call --print-reply --reply-timeout=3000 \
  --dest=com.raumfeld.hardwared /com/raumfeld/hardwared \
  org.freedesktop.DBus.Properties.Get \
  string:com.raumfeld.hardwared string:PowerState 2>/dev/null || true
grep snd_soc_s800 /proc/modules || echo "sound driver not loaded"
for fd in /proc/[0-9]*/fd/*; do
  case "$(readlink "$fd" 2>/dev/null)" in
    /dev/snd/*) pid=${fd#/proc/}; pid=${pid%%/*}
      echo "$(cat "/proc/$pid/comm" 2>/dev/null) ($pid): $(readlink "$fd")" ;;
  esac
done

echo "=== Standby and resource log ==="
logread 2>/dev/null | grep -E "PowerStateHandler|ResourceLock|remove module|setPowerState" | tail -n 30 || true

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
