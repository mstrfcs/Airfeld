#!/bin/sh
set -eu

BASE=/opt/shairport-sync
INIT=/etc/init.d/S99shairport-sync
BACKUP_DIR=/opt/airplay-backups
REPO_DIR=$(cd "$(dirname "$0")/.." && pwd)
BINARY="$REPO_DIR/artifacts/shairport-sync"

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

[ "$(id -u)" = "0" ] || fail "run this installer as root"
case "$(uname -m)" in
  armv7*) ;;
  *) fail "this integration is only for an ARMv7 Connector 2" ;;
esac

for command_name in awk cat cp curl dbus-send grep hostname logger mkdir \
  netstat od pidof rm rmdir sed sleep tail tar tr usleep; do
  command -v "$command_name" >/dev/null 2>&1 || fail "missing required command: $command_name"
done

grep -q 'Connector' /proc/asound/cards 2>/dev/null || fail "expected Connector ALSA card not found"
grep -q '00-00.*playback.*capture' /proc/asound/pcm 2>/dev/null || fail "expected analog playback/capture PCM hw:0,0 not found"
[ -e /proc/asound/card0/pcm0p/sub0/status ] || fail "analog playback status not found"
[ -x /etc/init.d/S99master-process ] || fail "S99master-process not found"
pidof master-process >/dev/null 2>&1 || fail "master-process is not running"
pidof renderer >/dev/null 2>&1 || fail "renderer is not running"

[ -f "$BINARY" ] || fail "artifacts/shairport-sync is missing; build it yourself as documented in BUILDING.md"
[ -x "$BINARY" ] || fail "artifacts/shairport-sync is not executable (run chmod 755)"

for source_file in \
  "$REPO_DIR/config/shairport-sync.conf" \
  "$REPO_DIR/scripts/switch-audio" \
  "$REPO_DIR/init/S99shairport-sync"; do
  [ -f "$source_file" ] || fail "repository file missing: $source_file"
done

magic=$(od -An -tx1 -N4 "$BINARY" 2>/dev/null | tr -d ' \n')
[ "$magic" = "7f454c46" ] || fail "artifacts/shairport-sync is not an ELF executable"

echo "This writes a locally supplied executable and integration files."
echo "It will not stop or modify S99master-process and will not reboot."
printf "Continue? [y/N] "
read answer
case "$answer" in
  y|Y|yes|YES) ;;
  *) echo "Cancelled."; exit 0 ;;
esac

mkdir -p "$BACKUP_DIR"
timestamp=$(date +%Y%m%d-%H%M%S 2>/dev/null || echo unknown)
backup="$BACKUP_DIR/airplay-pre-install-$timestamp.tar"
set -- etc/init.d/S99master-process
[ -e "$BASE" ] && set -- "$@" opt/shairport-sync
[ -e "$INIT" ] && set -- "$@" etc/init.d/S99shairport-sync
tar cf "$backup" -C / "$@"
echo "Backup created: $backup"

if [ -x "$INIT" ]; then
  "$INIT" stop || true
fi

mkdir -p "$BASE"
cp "$BINARY" "$BASE/shairport-sync"
cp "$REPO_DIR/config/shairport-sync.conf" "$BASE/shairport-sync.conf"
cp "$REPO_DIR/scripts/switch-audio" "$BASE/switch-audio"
cp "$REPO_DIR/init/S99shairport-sync" "$INIT"
chmod 755 "$BASE/shairport-sync" "$BASE/switch-audio" "$INIT"
chmod 600 "$BASE/shairport-sync.conf"

"$INIT" start
sleep 2
[ -s /run/shairport-sync.pid ] || fail "Shairport did not create its PID file"
pid=$(cat /run/shairport-sync.pid)
kill -0 "$pid" 2>/dev/null || fail "Shairport failed to remain running"

echo "Installation complete. Shairport Sync PID: $pid"
echo "Run scripts/diagnose.sh and complete the playback tests in README.md."
