# Architecture decisions

These compact ADRs describe current choices. “Recorded” means existing project
documentation reports the result; the empty initial Git history provides no
contemporaneous commit evidence.

## D-001 — Use Shairport Sync

- **Context:** A maintained native RAOP receiver with ALSA and embedded-Linux
  support was needed.
- **Decision:** Shairport Sync 4.3.7.
- **Consequences:** Mature protocol/audio handling, but an old pinned upstream
  version and several build dependencies.
- **Revisit when:** A newer version can be built against glibc 2.23 and passes
  the complete hardware matrix.

## D-002 — Classic AirPlay 1 only

- **Context:** The target is small and legacy; AirPlay 2 adds NQPTP and further
  dependencies/complexity.
- **Decision:** Build classic AirPlay 1 with no AirPlay 2/NQPTP.
- **Consequences:** Leaner integration, but sender compatibility can age.
- **Revisit when:** Classic RAOP becomes unusable or a bounded AirPlay 2 port is
  proven on this hardware.

## D-003 — Cross-compile off-device

- **Context:** The Connector lacks compiler, `ldd`, `aplay`, memory and storage
  headroom for a safe native toolchain.
- **Decision:** ARMv7 hard-float cross-build against glibc-2.23-compatible ABI.
- **Consequences:** Controlled ABI; sysroot provenance/reproducibility burden.
- **Revisit when:** A reproducible public toolchain/sysroot is documented.

## D-004 — Never stop `master-process`

- **Context:** Recorded experiment removed the ALSA card until reboot.
- **Decision:** Treat stop as prohibited; do not kill supervised `renderer`.
- **Consequences:** Integration must cooperate with firmware resource APIs.
- **Revisit when:** Only with vendor-grade understanding and disposable test
  hardware—not as ordinary operation.

## D-005 — Cooperative resource hand-off

- **Context:** Renderer and Shairport need exclusive analog PCM access.
- **Decision:** UPnP stop, `hardwared` wake-up and D-Bus revoke, PCM closure
  polling, hidden-mute clearing and an atomic lock directory. Release sends no
  grant (KI-001).
- **Consequences:** Preserves stock renderer and app-visible stop; depends on
  undocumented/device-specific interfaces and has best-effort branches.
- **Revisit when:** A supported shared/mixing API or more robust firmware API is
  demonstrated.

## D-006 — External Avahi

- **Context:** Firmware already provides Avahi; reducing linked components is
  useful on the target.
- **Decision:** Shairport external-mDNS backend.
- **Consequences:** No Avahi library in the binary; runtime depends on firmware
  tools/service.
- **Revisit when:** Firmware Avahi proves unreliable or unavailable.

## D-007 — Static selected dependencies, dynamic platform ABI

- **Context:** Exact OpenSSL/libconfig/popt versions were needed while ALSA and
  glibc had to match firmware ABI.
- **Decision:** Static OpenSSL 1.1.1w, libconfig 1.7.3, popt 1.19; dynamic
  firmware ALSA/glibc-family libraries.
- **Consequences:** Portable single application binary but license obligations
  (especially LGPL relinking) and obsolete OpenSSL risk; target ABI dependency
  remains.
- **Revisit when:** A dynamic or updated dependency set is available on target,
  or compliant binary distribution packaging is prepared.

## D-008 — No binaries in Git

- **Context:** The prior executable included static third-party components and
  depended on a private sysroot/toolchain.
- **Decision:** Publish only original scripts/docs/build recipe; user builds.
- **Consequences:** Less convenient but conservative provenance and licensing.
- **Revisit when:** Source provenance, corresponding sources/object files,
  notices, reproducible build and hashes are complete and reviewed.

## D-009 — Playback hooks, not connection ownership

- **Context:** Holding ALSA while a sender was connected but idle blocked stock
  playback.
- **Decision:** Acquire before actual playback and release after playback ends.
- **Consequences:** Better coexistence; transition timing and rapid resume need
  careful testing.
- **Revisit when:** Shairport hook semantics change or a shared audio layer works.

## Rejected alternatives

- Firmware UDS PCM: required socket was absent.
- Stop master process / kill renderer: unsafe or supervisor behaviour unknown.
- Fixed UPnP port: port is dynamic.
- Permanent ALSA ownership: blocks Raumfeld while AirPlay is merely connected.
- Firmware flashing: outside project scope and safety policy.
