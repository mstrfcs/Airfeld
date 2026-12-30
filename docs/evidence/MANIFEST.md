# Evidence manifest

## Manifest state

**Overall status:** NOT TESTED

This is a template. No Connector commands have been run and no device output
is stored in `raw/`.

## Collection metadata

| Field | Value |
|---|---|
| Session ID | NOT TESTED |
| Collection start/end (UTC) | NOT TESTED |
| Connector time/timezone | NOT TESTED |
| Firmware reported by device | UNKNOWN |
| Repository revision | No commit exists at template creation time |
| Operator approval scope | Read-only baseline only; not exercised |

## Required checks

| Check | Status | Provenance | Raw evidence |
|---|---|---|---|
| Repository `git status --short --branch` | PASS | Workstation-verified | Not retained as device evidence |
| Repository `git diff --check` | PASS | Workstation-verified | Not retained as device evidence |
| Repository shell syntax check | PASS | Workstation-verified | Not retained as device evidence |
| Connector preflight | NOT TESTED | UNRESOLVED | None |
| Platform and libc | NOT TESTED | UNRESOLVED | None |
| ALSA inventory and handles | NOT TESTED | UNRESOLVED | None |
| Required processes | NOT TESTED | UNRESOLVED | None |
| Installed files and init | NOT TESTED | UNRESOLVED | None |
| D-Bus | NOT TESTED | UNRESOLVED | None |
| UPnP | NOT TESTED | UNRESOLVED | None |
| Avahi/RAOP | NOT TESTED | UNRESOLVED | None |
| Shairport configuration/hooks | NOT TESTED | UNRESOLVED | None |
| Installed-file SHA-256 hashes | NOT TESTED | UNRESOLVED | None |
| Storage and mount options | NOT TESTED | UNRESOLVED | None |
| Standby/LED/button observation | NOT TESTED | UNRESOLVED | None |
| Repository privacy review | PASS | Repository-verified | No device output present |

## Commands executed on Connector

None.

For a real session, record each command exactly, its UTC start time, exit
status and output filename. Pipelines must be recorded in full. A missing tool
or path is evidence and should produce `UNKNOWN`, not be silently omitted.

## File inventory and hashes

None. For a real session, list every file under `raw/` with its SHA-256 and
also list device-side SHA-256 values for each relevant installed file. Keep
collector-file hashes and installed-file hashes in separate columns.

## Redaction log

No redactions: no device output was collected.

For a real session, record the source command, output file, categories removed,
placeholder names and whether whole lines were omitted. Never record the
original private values or a reversible mapping.

## Deviations and limitations

- No Connector connection was made.
- Current physical state cannot be inferred from repository documentation.
- The repository has no commits, so evidence cannot yet name a Git commit.
