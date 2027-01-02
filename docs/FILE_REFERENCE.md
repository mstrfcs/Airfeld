# File reference

All paths are repository-relative. Files under `work/` and `artifacts/` are
local, ignored inputs/outputs and are not part of the repository.

## Repository control and licensing

### `AGENTS.md`

- **Purpose/caller:** Mandatory orientation for future agents and developers.
- **Inputs/outputs:** Reads project state; produces no runtime output.
- **Side effects/dependencies/failure:** None. Becomes dangerous only if safety
  rules drift from code or device evidence.
- **Safe changes/tests:** Update alongside architecture and known issues; check
  links and contradictions.

### `CLAUDE.md`

- **Purpose/caller:** Loads `AGENTS.md` in Claude Code and points to the guided
  setup. Keep rules in `AGENTS.md`, not here.

### `.gitattributes`, `.gitignore`

- **Purpose/caller:** Git line-ending policy and exclusion of local build,
  binary, credential and temporary material.
- **Inputs/outputs:** Interpreted by Git; affects tracking/checkout only.
- **Side effects:** A broad ignore rule can hide needed compliance inputs.
- **Safe changes/tests:** Use `git check-ignore -v PATH`, `git status --ignored`.

### `LICENSE`, `THIRD_PARTY_NOTICES.md`

- **Purpose/caller:** MIT terms for original project material and third-party
  dependency/redistribution boundary.
- **Side effects:** Legal/compliance meaning; do not casually broaden scope.
- **Safe changes/tests:** Provenance review; verify every external link and
  compare dependency versions with the build script.

## Public and developer documentation

### `README.md`, `BUILDING.md`

- **Purpose:** Public overview and concise build entry point.
- **Callers:** Humans, GitHub rendering.
- **Dependencies:** Detailed documents under `docs/` and upstream links.
- **Failure:** Overstating test coverage or binary availability is hazardous.
- **Safe changes/tests:** Link check, version/path grep, compare against scripts.

### `docs/*.md`

- **Purpose:** Guided setup, SSH access, architecture, history, build, installation, operations, testing,
  recovery, known issues, decisions and this index.
- **Inputs/outputs:** Repository evidence and recorded observations; no runtime
  side effects.
- **Failure:** Confusing recorded claims with current proof.
- **Safe changes/tests:** Preserve evidence labels; validate Markdown links and
  Mermaid; run contradiction/version scans.

### `docs/evidence/`

- **Purpose:** Account-independent hand-off of dated, anonymized device
  observations, command provenance and pass/fail state.
- **Inputs/outputs:** Read-only Connector observations. No keys, addresses,
  stable device identifiers or personal data may be committed.
- **Failure:** A template, undocumented redaction or stale capture can be
  mistaken for current proof.
- **Safe changes/tests:** Follow `docs/evidence/README.md`; keep uncollected
  fields `NOT TESTED` or `UNKNOWN` and record every redaction.

## Build and configuration

### `build/build-armv7.sh`

- **Purpose:** Build OpenSSL, libconfig, popt and Shairport Sync for ARMv7.
- **Caller:** Developer in a prepared POSIX cross-build environment.
- **Inputs:** `SYSROOT`, optional `CROSS_COMPILE`, `JOBS`, `WORK`; exact source
  directories under `work/sources`.
- **Outputs:** Build trees and static libraries under `work/`; final
  `work/stage/shairport-sync`.
- **Side effects:** Cleans OpenSSL source build state and removes component build
  subdirectories; can consume substantial disk space.
- **Dependencies:** GNU cross tools, autotools, make, Perl, lawful sysroot.
- **Failure:** `set -eu` aborts; partial cached stage can remain.
- **Safe changes:** Version bumps and flags require clean-build, ELF, runtime and
  license review. Do not “simplify” sysroot controls.
- **Tests:** Shell syntax, clean build, `file`, `readelf`, `objdump`, SHA-256,
  physical-device tests.

### `config/shairport-sync.conf`

- **Purpose:** Receiver name, ALSA/external-mDNS backend, session hooks, timeout
  and volume settings.
- **Caller:** Shairport through the init script.
- **Inputs:** Shairport config parser; fixed installed hook paths.
- **Outputs/side effects:** Controls RAOP advertisement, playback transitions,
  ALSA format and volume mapping.
- **Dependencies:** Build must support OpenSSL, external mDNS and ALSA.
- **Failure:** Syntax/path errors can prevent start or resource release.
- **Safe changes:** Receiver name and carefully tested volume values. Backend,
  hook and timeout changes require full transition testing.
- **Tests:** Shairport config/startup, discovery, all playback transitions.

## Connector scripts

### `scripts/install.sh`

- **Purpose/caller:** Interactive root installer invoked manually on Connector.
- **Inputs:** Repository layout, local executable at `artifacts/shairport-sync`,
  system identity/process state and user confirmation.
- **Outputs:** Dated TAR, installed directory/init file, running process/PID.
- **Side effects:** Writes `/opt` and `/etc/init.d`; stops an existing Shairport
  service; never intentionally stops master-process.
- **Dependencies:** Commands enumerated in the script plus `chmod`, `date`,
  `id`, `kill`, `uname` and shell built-ins (not all are explicitly preflighted).
- **Failure:** `set -eu` aborts; failure after copying may leave a partial install.
- **Safe changes:** Improve preflight/transactionality without touching stock
  services; always retain backup-before-write semantics.
- **Tests:** Shell syntax, mock filesystem tests, fresh/update install, rollback.

### `scripts/uninstall.sh`

- **Purpose/caller:** Interactive complete integration removal by root.
- **Inputs:** Installed paths, user confirmation.
- **Outputs:** Dated pre-uninstall TAR, kept in `/opt/airplay-backups`; the
  integration files are removed.
- **Side effects:** Stops Shairport; recursively removes only fixed `BASE`;
  removes the resource lock.
- **Dependencies:** `tar`, filesystem tools, Shairport init/switch script.
- **Failure:** `set -eu`; best-effort stop/release may hide resource issues.
- **Safe changes:** Keep exact fixed targets and backup first; never broaden `rm`.
- **Tests:** Mock path test, physical uninstall, stock playback and reboot.

### `scripts/diagnose.sh`

- **Purpose/caller:** Read-only snapshot run manually/support tooling.
- **Inputs:** `/proc`, `/dev/snd`, processes, Avahi and syslog.
- **Outputs:** Standard output; may contain private runtime data.
- **Side effects:** None intended.
- **Dependencies/failure:** Missing tools/paths are tolerated with `|| true` in
  most sections; output can be incomplete without a non-zero exit.
- **Safe changes/tests:** Add labelled read-only checks; sanitize shared output.

### `scripts/switch-audio`

- **Purpose/caller:** `acquire`/`release` hooks called synchronously by Shairport
  and by init cleanup.
- **Inputs:** mode argument, local IP/logs/listeners, UPnP service description,
  D-Bus services, PCM status.
- **Outputs:** syslog entries; exit status; resource ownership transition.
- **Side effects:** Closes sockets inherited from Shairport (KI-010), creates/removes `/run` lock, sends UPnP `Stop`, sets `hardwared` power state,
  sends D-Bus revoke and clears hidden mute. Starts a background `watch`
  that pauses the sender and stops Shairport on standby and starts it on wake-up.
- **Dependencies:** `dbus-send`, `curl`, `hostname`, `awk`, `sed`, `grep`,
  `pidof`, `usleep`, `avahi-browse`, `rmmod`, `logger`, `/proc`.
- **Failure:** Revoke/PCM/mute failures roll back; UPnP failures continue;
  Lock-busy acquire exits success.
- **Safe changes:** Logging and bounded endpoint retry only after reproducing;
  never add renderer termination or master-process stop.
- **Tests:** Unit/mocked branches plus complete hardware matrix.

### `alternatives/`

- **Purpose:** Version of `switch-audio` that keeps AirPlay wake-up; not
  installed. See its README.

### `init/S99shairport-sync`

- **Purpose/caller:** Firmware SysV-style boot/shutdown or manual operator.
- **Inputs:** `start|stop|restart`, installed binary/config/switch script.
- **Outputs:** background process and `/run/shairport-sync.pid`.
- **Side effects:** Starts/terminates Shairport only; calls release on stop/fail.
- **Dependencies:** POSIX shell, `kill`, `sleep`, installed files, writable `/run`.
- **Failure:** Start removes stale PID, verifies liveness after one second and
  releases resources on early death. Stop does not force-kill after five seconds.
- **Safe changes:** Improve status/readiness carefully; maintain Shairport-only
  scope.
- **Tests:** Syntax, idempotent start, stale PID, normal/slow stop, boot/reboot.
