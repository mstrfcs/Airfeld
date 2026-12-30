# Evidence baseline procedure

This directory makes device evidence understandable without access to a
private account or earlier chats. It currently contains templates only. It is
not evidence that a Connector is reachable or working.

## Cold-start rules

Before touching a Connector, read `AGENTS.md`, the documents it requires, and
this file. Run the repository preflight from `AGENTS.md`. Start with the
read-only Connector preflight and stop if card 0, `hw:0,0`, `master-process`
or `renderer` is absent.

No Connector write, process signal, service action, init change, button press,
power operation or reboot belongs to baseline collection. If a necessary fact
cannot be learned read-only, mark it `UNKNOWN` or `NOT TESTED`.

## Evidence classes

Every conclusion must use exactly one provenance class:

1. **DEVICE-VERIFIED NOW** — supported by a dated file in `raw/` from the same
   collection session.
2. **DOCUMENTED ONLY** — copied from existing project documentation and not
   reverified during that session.
3. **UNRESOLVED** — unknown, conflicting, unavailable or deliberately not
   tested.

The result status is separate from provenance:

- `PASS`: observed result satisfies a documented expectation.
- `FAIL`: observed result contradicts a documented expectation.
- `UNKNOWN`: evidence was unavailable or ambiguous.
- `NOT TESTED`: the check was deliberately not performed.

## Privacy and raw-output policy

Forbidden repository content includes private IP addresses, MAC addresses,
RAOP device IDs, serial numbers, SSH host keys or key material, credentials,
usernames tied to a person, personal hostnames and unrelated log content.

Capture potentially sensitive command output outside the repository first.
Review it locally, then create the repository copy. Safe output may be copied
verbatim. Sensitive output must be redacted before it enters the repository,
must use a `.redacted.txt` suffix, and must be listed in the manifest with the
exact replacement classes used. Use stable placeholders within one session,
for example `<DEVICE_IP>`, `<DEVICE_MAC>`, `<DEVICE_ID>`, `<HOSTNAME>` and
`<PERSONAL_DATA>`. Never retain the original secret value, a reversible
mapping or a hash of a low-entropy identifier in Git.

Thus, “raw” means the least-processed repository-safe command output. It does
not override the prohibition on committing private data. Do not claim a
redacted file is byte-for-byte device output.

## Required read-only coverage

The collection session should cover:

| Area | Minimum observations |
|---|---|
| Platform | date/time with timezone, firmware, `uname`, architecture and glibc |
| ALSA | cards, PCM inventory, playback/capture status and open `/dev/snd` handles |
| Processes | `master-process`, `renderer`, `shairport-sync`, Avahi and relevant command lines with sensitive arguments removed |
| Installation | metadata for the Shairport init script and fixed `/opt/shairport-sync` paths; no broad filesystem crawl |
| D-Bus | bus availability, relevant names and read-only `HiddenMute` query |
| UPnP | locally observed renderer endpoint and service description only; never send `Stop` or `LeaveStandby` |
| Avahi | `_raop._tcp` discovery with addresses and stable IDs redacted |
| Configuration | installed Shairport settings and hook paths after credential/name review |
| Integrity | SHA-256 for each project-relevant installed regular file |
| Storage | free space, relevant mounts and mount options |
| Physical state | operator-observed standby, LEDs and button behaviour; otherwise `NOT TESTED` |

Use the commands already documented in `AGENTS.md`, `docs/OPERATIONS.md` and
`docs/RECOVERY.md`. Additional commands must be demonstrably read-only and
recorded verbatim in `MANIFEST.md`. Do not collect whole `/etc`, `/proc`, logs
or backup directories.

## File layout

- `BASELINE.md`: human-readable findings and the three provenance classes.
- `MANIFEST.md`: collection identity, commands, hashes, redactions and status.
- `raw/`: one narrowly scoped output file per command or logical check.

Use UTC in filenames (`YYYYMMDDTHHMMSSZ`) and record the Connector's displayed
time and collector time separately. A later session must not silently replace
older evidence; put superseded captures in a dated subdirectory or document
their removal explicitly.

## Completion rule

A baseline is complete only when its manifest references every raw file, every
required area has a status, privacy review is `PASS`, and all claims in
`BASELINE.md` link to evidence from the same session. Repository checks alone
can never promote a device claim to `DEVICE-VERIFIED NOW`.
