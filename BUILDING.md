# Building Shairport Sync for the Connector 2

For the developer-oriented clean-build procedure, failure catalogue and build
record requirements, also read [docs/BUILD.md](docs/BUILD.md).

This repository does not distribute a Shairport Sync executable. The following
records the build that produced the executable verified on Raumfeld firmware
2.21.0 and provides a reproducible starting point.

## Target contract

- ARMv7 hard-float EABI (`arm-linux-gnueabihf`)
- ELF interpreter `/lib/ld-linux-armhf.so.3`
- Linux 4.0.9
- glibc no newer than 2.23
- ALSA ABI supplied by firmware `libasound.so.2` (firmware reports ALSA 1.1.2)
- classic AirPlay 1; no AirPlay 2 and no NQPTP
- external mDNS through firmware-provided Avahi command-line tools

A current Linux distribution's ordinary ARM sysroot is unsafe: the linker may
emit GLIBC symbol requirements newer than 2.23. Use an ARM hard-float cross
toolchain and an ABI-compatible glibc-2.23 sysroot. Do not publish a sysroot
copied from Raumfeld firmware unless you have independently established the
right to redistribute every file in it.

## Exact upstream versions

Download or clone each source from its official upstream tag:

- Shairport Sync 4.3.7: <https://github.com/mikebrady/shairport-sync/releases/tag/4.3.7>
- OpenSSL 1.1.1w: <https://github.com/openssl/openssl/releases/tag/OpenSSL_1_1_1w>
- libconfig 1.7.3: <https://github.com/hyperrealm/libconfig/releases/tag/v1.7.3>
- popt 1.19: <https://github.com/rpm-software-management/popt/releases/tag/popt-1.19-release>
- alsa-lib 1.1.2 headers: <https://github.com/alsa-project/alsa-lib/releases/tag/v1.1.2>

Read the license files in every downloaded source tree. The repository does
not mirror those sources or their license files because it redistributes none
of them.

## Expected workspace

[`build/build-armv7.sh`](build/build-armv7.sh) expects:

```text
work/
  sources/
    shairport-sync-4.3.7/
    openssl-OpenSSL_1_1_1w/
    libconfig-1.7.3/
    popt-popt-1.19-release/
  sysroot/
  build/
  stage/
```

Set `CROSS_COMPILE` if the compiler prefix is not
`arm-linux-gnueabihf-`. Set `SYSROOT` to the absolute sysroot path. Required
host tools include a POSIX shell, make, autoconf, automake, libtool, pkg-config,
Perl and the cross compiler/binutils.

The sysroot must contain target headers and link-time files for glibc and ALSA.
The script does not copy target libraries into the output. A linker-name
symlink such as `usr/lib/libasound.so -> libasound.so.2` may be needed inside
your private sysroot.

## Build

```sh
export SYSROOT="$PWD/work/sysroot"
export CROSS_COMPILE=arm-linux-gnueabihf-
sh build/build-armv7.sh
```

The result is `work/stage/shairport-sync`. Copy it locally to
`artifacts/shairport-sync` only after verification. `artifacts/` is ignored by
Git and must not be committed without performing your own complete license
compliance analysis.

### Build container used on 2026-12-14

Ubuntu 16.04 provides a matching GCC 5.4 and glibc 2.23 cross toolchain, so no
firmware sysroot is needed apart from `libasound.so.2` for linking. ALSA headers
came from its `libasound2-dev`. popt's `configure.ac` needed its gettext version
lowered from 0.19.8 to 0.19.7. To run the result on a PC, use a current
`qemu-arm`; the version in Ubuntu 16.04 hangs during startup.

## Recorded configuration

The verified build configured Shairport Sync with:

```sh
LIBS="-ldl -pthread" ./configure \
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
```

OpenSSL 1.1.1w, libconfig 1.7.3 and popt 1.19 were linked statically.
ALSA and the glibc-family libraries remained dynamic. The observed dynamic
dependencies of the tested binary were:

```text
libasound.so.2
libm.so.6
libpthread.so.0
libc.so.6
libdl.so.2
```

Static libconfig linkage matters legally: LGPL-2.1 includes source and
relinking requirements for distribution of a linked executable. This
repository avoids that distribution question by publishing no executable,
object files, static libraries or third-party source. Anyone distributing a
binary must independently satisfy all applicable licenses; this document is
not legal advice.

## Verify before deployment

Use the cross-toolchain's inspection tools, not the Connector (which lacks
`file` and `ldd`):

```sh
file work/stage/shairport-sync
arm-linux-gnueabihf-readelf -h -l -d -V work/stage/shairport-sync
arm-linux-gnueabihf-objdump -p work/stage/shairport-sync
```

Confirm all of the following:

- 32-bit ARM, hard-float ABI;
- interpreter `/lib/ld-linux-armhf.so.3`;
- no GLIBC requirement newer than `GLIBC_2.23`;
- no unexpected dynamic library;
- no RPATH/RUNPATH pointing to a workstation path;
- version output is
  `4.3.7-OpenSSL-external_mdns-ALSA-sysconfdir:/opt/shairport-sync/etc`.

Finally run the read-only baseline checks on the target before installation.

## What was verified vs. inferred

Verified on the physical Connector: executable startup, AirPlay discovery and
audio, `hw:0,0` playback, renderer interruption, resource return on pause,
standby wake, init startup, and coexistence with Raumfeld playback.

Verified by build/ELF evidence: exact Shairport version string, link command,
static OpenSSL/libconfig/popt use and the listed dynamic dependencies.

Not independently reproduced from a clean public sysroot: a fully automated
from-scratch build. The original successful build used a private compatibility
sysroot and local compiler wrappers, neither of which is published here.
