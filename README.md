<a href="https://github.com/sponsors/stefanrenne"><img src="https://img.shields.io/badge/Sponsor-GitHub-ea4aaa?logo=githubsponsors&logoColor=white" alt="Sponsor on GitHub"></a>
<a href="https://paypal.me/srenne1"><img src="https://img.shields.io/badge/Donate-PayPal-00457C?logo=paypal&logoColor=white" alt="Donate with PayPal"></a>

# awdl-guard

Automatically disables AWDL (Apple Wireless Direct Link) on macOS while a game-streaming app (PXPlay, Sony's official PS Remote Play or chiaki-ng by default) is running, and re-enables it when the app quits.

## Why

AWDL powers AirDrop, Handoff and Sidecar. To do that, the Wi-Fi chip briefly hops to another channel about once a second. For normal use you never notice, but for game streaming (PS Remote Play, PXPlay, chiaki-ng, Moonlight, GeForce NOW) it shows up as regular latency spikes and stutter.

Measured on an M2 MacBook Air, pinging a wired PS5 over 5 GHz Wi-Fi:

| AWDL | Ping |
|---|---|
| on | 2.5–5 ms, with spikes of 25–90 ms roughly every second |
| off | 2.4–4.5 ms, flat |

Running `sudo ifconfig awdl0 down` once doesn't stick, because macOS brings AWDL back up within seconds. awdl-guard keeps it down for as long as the app is running.

## Requirements

- macOS (tested on an M2 MacBook Air)
- **PXPlay, PS Remote Play or chiaki-ng.** By default awdl-guard acts while a process named exactly `PXPlay`, `RemotePlay` (Sony's official PS Remote Play app, `/Applications/RemotePlay.app`) or `chiaki` (chiaki-ng, `/Applications/chiaki-ng.app`) runs. Without one of them it does nothing and AWDL stays on. You can configure other streaming apps (see [Configure](#configure)). PXPlay has been tested on an M2 MacBook Air. PS Remote Play and chiaki-ng are detected by their process names, `RemotePlay` and `chiaki`.

## How it works

A root LaunchDaemon runs `awdl-guard.sh`, which polls for any of the configured app processes:

- **App running:** checks `awdl0` every 0.5 s and forces it down whenever macOS raises it.
- **App quit:** brings `awdl0` up once, then checks every 2 s for the app.
- **Daemon stopped:** brings AWDL back up if it was guarding.

AWDL is only touched while the app runs. Outside of that, AirDrop and Handoff work normally.

## Install

```sh
./install.sh
```

Check that it runs:

```sh
sudo launchctl print system/nl.stefanrenne.awdl-guard | grep -E "state|pid"
```

## Configure

The apps are set in `nl.stefanrenne.awdl-guard.plist` (`APP_NAMES`, a comma-separated list). The default is:

```
PXPlay,RemotePlay,chiaki
```

Each entry is matched case-insensitively, in one of two ways:

- **Without a `/`:** the exact process name, e.g. `PXPlay` or `RemotePlay`. To find it, run `pgrep -il <name>` while the app is open.
- **With a `/`:** anywhere in the full command line, e.g. `RemotePlay.app/Contents/MacOS/`. This matches every process inside an app bundle, whatever its executable is called. To check it, run `pgrep -ilf "<entry>"` while the app is open.

An older plist with a single `APP_NAME` still works.

After changing it, run `./install.sh` again.

## Verify

```sh
ifconfig awdl0 | head -1   # "<UP," in flags = AWDL on
ping -i 0.2 <console-ip>   # should be flat while the app runs
```

## Uninstall

```sh
./uninstall.sh
```

## Notes

- Don't run it alongside other AWDL tools (AWDL Toggle, Ping Warden, WiFriedX). They fight over `awdl0`.
- The script runs as root, so it's installed as `root:wheel` and isn't writable by the user.
- If `bootstrap` fails with error 5, check System Settings → General → Login Items & Extensions → Allow in the Background.
