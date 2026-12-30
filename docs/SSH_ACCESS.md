# SSH access

Airfeld needs root SSH access to the Connector. Current stock firmware may not
offer a way to enable it. This project does not provide firmware, activation
files or a tested activation procedure.

## How the test device got access

According to the project owner, a hifi-forum.de user supplied an older firmware
that allows SSH to be enabled. The owner understands that Raumfeld offered this
function officially at the time and that it is probably no longer available.
The exact steps and versions were not recorded. The device later ran firmware
2.21.0, the only version Airfeld is documented as tested on.

## What the community reports

These are forum reports, not verified by this project:

- [SSH activation and downgrade guide](https://www.hifi-forum.de/viewthread-212-2470.html)
  (German): activation works only with certain older or beta versions and
  requires reinstalling firmware from a USB stick. This deletes device settings.
- The same thread reports that SSH usually survived later online updates. An
  [older thread](http://www.hifi-forum.de/viewthread-212-1272-9.html) contains
  conflicting reports of access being lost after an update.
- Firmware images are not published in the guide. Its author shares them on
  request.

## Risks

- Reinstalling or downgrading firmware can make the device unusable. It is
  outside the scope of Airfeld and at your own risk.
- Use only firmware made for your exact model, from a source you trust.
- Root login was reported to work without a password right after activation. Set
  a strong root password immediately and never expose SSH to the internet.
- Do not add firmware images or activation files to this repository.

## Check existing access

```sh
ssh root@CONNECTOR_ADDRESS 'uname -m'
```

The expected output starts with `armv7`. Old SSH servers may offer only legacy
algorithms. If the connection fails for that reason, allow the algorithm named
in the error message for this one host only.

## Rules for AI agents

- Ask whether SSH access already works. If not, stop the installation and point
  the user to this page.
- Do not flash, downgrade or modify firmware, and do not download firmware or
  activation files. The device owner decides on and carries out these steps.
- Do not ask for passwords or private keys in the chat.
