# Third-party software

The root `LICENSE` covers only original integration scripts and documentation
in this repository. Third-party projects keep their own copyright and license
terms. Nothing here relicenses them.

Specifically, the project license covers `.gitattributes`, `.gitignore`, the
root Markdown documentation, and the original files under `build/`, `config/`,
`docs/`, `init/`, `scripts/` and `alternatives/`, except `build/patches/`. Those
files describe or integrate third-party interfaces but contain no copied
third-party source code. The Shairport Sync patch includes a few unchanged
upstream context lines and is distributed under the upstream license in
[build/patches/LICENSE](build/patches/LICENSE). If a future
contributor adds third-party material, that material must be identified and
kept under its own applicable license rather than assumed to be MIT-licensed.

## Distribution statement

**No third-party executable, library, source tree, firmware component, sysroot,
object file or generated third-party artifact is redistributed in this
repository.** Apart from the context lines in the Shairport Sync patch, no
third-party content is included, so other upstream license texts are linked
rather than copied.

| Project | Version | License identified at that version | Use | Redistributed here | Official source |
|---|---:|---|---|---|---|
| Shairport Sync | 4.3.7 | Multiple permissive notices: principal Shairport/Shairport Sync code uses the MIT-style license recorded in upstream `LICENSES`; bundled files retain individual notices | Built into the required executable | Patch context lines only; user must obtain/build | [release 4.3.7](https://github.com/mikebrady/shairport-sync/releases/tag/4.3.7) |
| OpenSSL | 1.1.1w | Dual OpenSSL License and Original SSLeay License | Statically linked by the recorded build | No; user must obtain/build | [release OpenSSL_1_1_1w](https://github.com/openssl/openssl/releases/tag/OpenSSL_1_1_1w) |
| libconfig | 1.7.3 | GNU LGPL v2.1 or later, as stated by upstream | Statically linked by the recorded build | No; user must obtain/build | [release v1.7.3](https://github.com/hyperrealm/libconfig/releases/tag/v1.7.3) |
| popt | 1.19 | MIT-style license in upstream `COPYING` | Statically linked by the recorded build | No; user must obtain/build | [release popt-1.19-release](https://github.com/rpm-software-management/popt/releases/tag/popt-1.19-release) |
| alsa-lib | 1.1.2 target ABI | GNU LGPL v2.1 or later (library source; individual files may carry notices) | Headers/link-time ABI at build; firmware library loaded dynamically | No; user obtains headers; runtime comes from device | [release v1.1.2](https://github.com/alsa-project/alsa-lib/releases/tag/v1.1.2) |
| GNU C Library | 2.23 target ABI | GNU LGPL v2.1 or later plus component-specific notices | Toolchain/sysroot at build; firmware libraries loaded dynamically | No; runtime comes from device | [glibc 2.23 release](https://sourceware.org/git/?p=glibc.git;a=tag;h=refs/tags/glibc-2.23) |
| Avahi | firmware-provided; exact package revision not established | GNU LGPL v2.1 or later for libraries and mixed licenses across the project | External mDNS runtime commands; not linked into the recorded executable | No; runtime comes from device | [Avahi upstream](https://github.com/avahi/avahi) |

## Used by this project

Shairport Sync is the receiver. OpenSSL, libconfig and popt are build/link
dependencies in the recorded build. ALSA and glibc are dynamic runtime
dependencies. Avahi is invoked externally for mDNS advertisement. The firmware
D-Bus services, BusyBox utilities and `curl` are runtime prerequisites used by
the integration scripts but are neither linked nor redistributed.

## Redistributed with this repository

Only the upstream context lines contained in
`build/patches/shairport-sync-4.3.7-dacp-env.patch`; see its license file.

## Must be obtained or built separately

- Obtain Shairport Sync 4.3.7, OpenSSL 1.1.1w, libconfig 1.7.3 and popt 1.19
  from the exact official release links above, review their included license
  files, and build them using [BUILDING.md](BUILDING.md).
- Obtain alsa-lib 1.1.2 headers from its official tag. Use an independently
  lawful ARM hard-float glibc-2.23-compatible sysroot for linking.
- Do not copy firmware files into a public repository merely because they are
  present on a device.

## Redistribution consequences relevant to downstream users

- Distributing Shairport Sync requires preserving all applicable upstream and
  individual-file copyright/license notices.
- Distributing a binary statically linked with libconfig invokes LGPL-2.1
  requirements, including availability of corresponding library source and a
  practical means to relink with a modified library (commonly suitable object
  files or another compliant mechanism).
- Distributing OpenSSL 1.1.1w in binary form requires the notices and
  acknowledgements in its exact dual license; export rules may also apply.
- Distributing popt requires retaining its copyright and permission notice.

This is a technical inventory, not legal advice. The repository's policy is to
avoid redistribution where the complete downstream obligation set has not
been assembled and verified.
