# Build guide

This expands [the public build summary](../BUILDING.md). No binary, toolchain,
source archive, sysroot or object file is included.

## Host requirements

A POSIX build environment with sufficient temporary disk space and:

- `make`, `autoconf`, `automake`, `libtool`, `pkg-config`, Perl;
- ARM GNU hard-float compiler/binutils using the
  `arm-linux-gnueabihf-` prefix or an explicitly supplied equivalent;
- `file`, cross `readelf`, cross `objdump`, and a SHA-256 utility;
- a lawfully obtained ARM hard-float sysroot compatible with glibc 2.23;
- exact upstream source trees listed below.

The reference script writes beneath ignored `work/`. Check free space before a
clean build. Do not place firmware-derived sysroots in Git.

## Target and versions

| Item | Required/recorded value |
|---|---|
| Device | Raumfeld Connector 2 / TI AM33xx |
| Kernel ABI target | Linux 4.0.9 |
| Architecture | 32-bit ARMv7 hard-float (`arm-linux-gnueabihf`) |
| ELF interpreter | `/lib/ld-linux-armhf.so.3` |
| glibc ceiling | 2.23 |
| ALSA ABI | firmware `libasound.so.2`, reported ALSA 1.1.2 |
| Shairport Sync | 4.3.7, classic AirPlay 1 |
| OpenSSL | 1.1.1w, static |
| libconfig | 1.7.3, static |
| popt | 1.19, static |
| mDNS | external Avahi; not linked |

Runtime dependencies recorded for the previously tested binary were
`libasound.so.2`, `libm.so.6`, `libpthread.so.0`, `libc.so.6` and `libdl.so.2`.
No binary is present here to re-check that claim.

## Inputs

Obtain official releases linked in [BUILDING.md](../BUILDING.md) and extract to:

```text
work/sources/shairport-sync-4.3.7/
work/sources/openssl-OpenSSL_1_1_1w/
work/sources/libconfig-1.7.3/
work/sources/popt-popt-1.19-release/
```

Prepare the sysroot outside version control. It needs target glibc and ALSA
headers/link-time files. `build/build-armv7.sh` checks only the ALSA header
directory and source paths; it does not comprehensively validate sysroot age.

## Clean, reproducible invocation

The script caches staged static libraries, so remove only the ignored build
workspace when a genuinely clean build is intended:

```sh
# STATE-CHANGING ON WORKSTATION: verify this exact path before removal
rm -rf -- "$PWD/work/build" "$PWD/work/stage"

export SYSROOT="$PWD/work/sysroot"
export CROSS_COMPILE=arm-linux-gnueabihf-
export JOBS=2
sh build/build-armv7.sh
```

Do not run the removal command if `PWD` is not the repository root. Sources
remain under `work/sources`; the result is `work/stage/shairport-sync`.

The script applies `-O2 -pipe -fPIC -std=gnu99`, `--sysroot`, stage/sysroot
include and library paths. OpenSSL uses `linux-generic32 no-shared no-asm
no-tests`. libconfig and popt use static-only configurations. Shairport uses:

```text
--host=arm-linux-gnueabihf
--prefix=/opt/shairport-sync
--sysconfdir=/opt/shairport-sync/etc
--with-os=linux
--without-pkg-config
--with-alsa
--with-external-mdns
--with-ssl=openssl
--without-create-user-group
--without-configfiles
```

## Verification

```sh
file work/stage/shairport-sync
arm-linux-gnueabihf-readelf -h -l -d -V work/stage/shairport-sync
arm-linux-gnueabihf-objdump -p work/stage/shairport-sync
sha256sum work/stage/shairport-sync
```

Require 32-bit ARM hard-float, the expected interpreter, no GLIBC version above
2.23, only expected `NEEDED` libraries, and no workstation RPATH/RUNPATH. On a
compatible isolated target or emulator, version output should be:

```text
4.3.7-OpenSSL-external_mdns-ALSA-sysconfdir:/opt/shairport-sync/etc
```

Copy to ignored `artifacts/shairport-sync` only after verification. Record the
source archive hashes, toolchain version, sysroot provenance, command line,
binary SHA-256 and inspection output in a local build record. Do not commit the
binary without a separate license/provenance decision.

## Common failures

- `GLIBC_x.y not found`: sysroot/toolchain introduced symbols newer than 2.23.
- `-lasound` missing: add the linker-name file in the private sysroot; never
  copy a device library into the repository.
- Host libraries selected: inspect verbose link commands and RPATH; correct
  `SYSROOT`, `CPPFLAGS` and `LDFLAGS`.
- Configure tries to execute target code: ensure correct `--host` and cached
  cross-compile answers rather than running ARM output on the host.
- Unexpected shared dependencies: inspect `readelf -d`; rebuild the intended
  static dependencies.
- OpenSSL assembly failure: the recipe deliberately uses `no-asm`.

## Reproducibility and licensing limits

The script documents the successful recipe but a clean build from a public,
redistributable sysroot is not yet recorded. OpenSSL 1.1.1w is unsupported and
retained for legacy compatibility. Static libconfig linkage has LGPL relinking
implications for anyone distributing a binary. Full details are in
[THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md).
