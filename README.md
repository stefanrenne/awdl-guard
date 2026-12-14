# awdl-guard

Automatically disables AWDL (Apple Wireless Direct Link) on macOS while a game-streaming app (PXPlay by default) is running, and re-enables it when the app quits.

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
- **PXPlay.** awdl-guard is built around PXPlay. By default it only acts while a process named exactly `PXPlay` is running. Without PXPlay it does nothing and AWDL stays on. You can configure another streaming app instead (see [Configure](#configure)), but only PXPlay has been tested.

## How it works

A root LaunchDaemon runs `awdl-guard.sh`, which polls for the app process:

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

The app name is set in `nl.stefanrenne.awdl-guard.plist` (`APP_NAME`, default `PXPlay`). It's matched case-insensitively against the exact process name. To find the name, run this while the app is open:

```sh
pgrep -il <name>
```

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
