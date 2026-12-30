#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
WORK=${WORK:-"$ROOT/work"}
SRC="$WORK/sources"
BUILD="$WORK/build"
STAGE="$WORK/stage"
SYSROOT=${SYSROOT:?set SYSROOT to an ARM hard-float glibc-2.23-compatible sysroot}
CROSS_COMPILE=${CROSS_COMPILE:-arm-linux-gnueabihf-}
JOBS=${JOBS:-2}

CC="${CROSS_COMPILE}gcc --sysroot=$SYSROOT"
CXX="${CROSS_COMPILE}g++ --sysroot=$SYSROOT"
AR=${CROSS_COMPILE}ar
RANLIB=${CROSS_COMPILE}ranlib

for tool in "${CROSS_COMPILE}gcc" "$AR" "$RANLIB" make autoreconf; do
  command -v "$tool" >/dev/null 2>&1 || { echo "missing tool: $tool" >&2; exit 1; }
done

for path in \
  "$SRC/shairport-sync-4.3.7" \
  "$SRC/openssl-OpenSSL_1_1_1w" \
  "$SRC/libconfig-1.7.3" \
  "$SRC/popt-popt-1.19-release" \
  "$SYSROOT/usr/include/alsa"; do
  [ -e "$path" ] || { echo "missing required source/sysroot path: $path" >&2; exit 1; }
done

mkdir -p "$BUILD" "$STAGE"
export CC CXX AR RANLIB
export PKG_CONFIG_LIBDIR="$STAGE/lib/pkgconfig"
export PKG_CONFIG_PATH="$STAGE/lib/pkgconfig"
export CPPFLAGS="-I$STAGE/include -I$SYSROOT/usr/include"
export CFLAGS="-O2 -pipe -fPIC -std=gnu99"
export LDFLAGS="--sysroot=$SYSROOT -L$STAGE/lib -L$SYSROOT/lib -L$SYSROOT/usr/lib"

echo "== OpenSSL 1.1.1w: local static build =="
if [ ! -f "$STAGE/lib/libcrypto.a" ]; then
  cd "$SRC/openssl-OpenSSL_1_1_1w"
  make clean >/dev/null 2>&1 || true
  ./Configure linux-generic32 no-shared no-asm no-tests \
    --prefix=/ --openssldir=/ssl -fPIC
  make -j"$JOBS" build_libs
  make install_sw DESTDIR="$STAGE"
fi

echo "== libconfig 1.7.3: local static build =="
if [ ! -f "$STAGE/lib/libconfig.a" ]; then
  cd "$SRC/libconfig-1.7.3"
  autoreconf -fi
  rm -rf "$BUILD/libconfig"
  mkdir -p "$BUILD/libconfig"
  cd "$BUILD/libconfig"
  "$SRC/libconfig-1.7.3/configure" \
    --host=arm-linux-gnueabihf --prefix=/ \
    --disable-shared --enable-static --disable-examples --disable-cxx
  make -j"$JOBS"
  make install DESTDIR="$STAGE"
fi

echo "== popt 1.19: local static build =="
if [ ! -f "$STAGE/lib/libpopt.a" ]; then
  cd "$SRC/popt-popt-1.19-release"
  autoreconf -fi
  rm -rf "$BUILD/popt"
  mkdir -p "$BUILD/popt"
  cd "$BUILD/popt"
  "$SRC/popt-popt-1.19-release/configure" \
    --host=arm-linux-gnueabihf --prefix=/ \
    --disable-shared --enable-static
  make -j"$JOBS"
  make install DESTDIR="$STAGE"
fi

echo "== Shairport Sync 4.3.7: classic AirPlay 1 =="
cd "$SRC/shairport-sync-4.3.7"
# Passes the sender's DACP ID and token to the session hooks (KI-008).
if ! grep -q SHAIRPORT_DACP_ID rtsp.c; then
  patch -p1 < "$ROOT/build/patches/shairport-sync-4.3.7-dacp-env.patch"
fi
autoreconf -fi
rm -rf "$BUILD/shairport-sync"
mkdir -p "$BUILD/shairport-sync"
cd "$BUILD/shairport-sync"
LIBS="-ldl -pthread" "$SRC/shairport-sync-4.3.7/configure" \
  --host=arm-linux-gnueabihf \
  --prefix=/opt/shairport-sync \
  --sysconfdir=/opt/shairport-sync/etc \
  --with-os=linux \
  --without-pkg-config \
  --with-alsa \
  --with-external-mdns \
  --with-ssl=openssl \
  --without-create-user-group \
  --without-configfiles
make -j"$JOBS"
cp shairport-sync "$STAGE/shairport-sync"
chmod 755 "$STAGE/shairport-sync"

echo "== Inspect; do not publish without your own license review =="
file "$STAGE/shairport-sync" 2>/dev/null || true
"${CROSS_COMPILE}readelf" -h -l -d -V "$STAGE/shairport-sync"
