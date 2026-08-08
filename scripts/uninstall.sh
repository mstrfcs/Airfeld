#!/bin/sh
set -eu

BASE=/opt/shairport-sync
INIT=/etc/init.d/S99shairport-sync
BACKUP_DIR=/opt/airplay-backups

[ "$(id -u)" = "0" ] || { echo "ERROR: run as root" >&2; exit 1; }

echo "This will stop and remove only the Shairport Sync integration."
printf "Continue? [y/N] "
read answer
case "$answer" in
  y|Y|yes|YES) ;;
  *) echo "Cancelled."; exit 0 ;;
esac

mkdir -p "$BACKUP_DIR"
timestamp=$(date +%Y%m%d-%H%M%S 2>/dev/null || echo unknown)
backup="$BACKUP_DIR/airplay-pre-uninstall-$timestamp.tar"
set -- etc/init.d/S99master-process
[ -e "$BASE" ] && set -- "$@" opt/shairport-sync
[ -e "$INIT" ] && set -- "$@" etc/init.d/S99shairport-sync
tar cf "$backup" -C / "$@"
echo "Backup created: $backup"

if [ -x "$INIT" ]; then
  "$INIT" stop || true
elif [ -x "$BASE/switch-audio" ]; then
  "$BASE/switch-audio" release || true
fi

rm -f "$INIT"
rm -rf "$BASE"
rm -f /run/shairport-sync.pid
rmdir /run/shairport-sync-resource.lock 2>/dev/null || true

dbus-send --system --type=method_call --print-reply --reply-timeout=5000 \
  --dest=com.raumfeld.consumer.Renderer \
  /com/raumfeld/consumer/Renderer \
  com.raumfeld.consumer.GrantResources >/dev/null 2>&1 || true

echo "Shairport integration removed. S99master-process was not changed."
