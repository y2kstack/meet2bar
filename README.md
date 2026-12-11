# Meet2Bar

A tiny macOS menu bar app (plus a CLI) to control the **OBSBOT Meet 2** webcam without OBSBOT Center.

No background bloat, no virtual camera. OBS, Zoom, Meet and everything else use the Meet 2 directly, and Meet2Bar just flips the camera's settings over USB using OBSBOT's official SDK.

<!-- screenshot: add docs/screenshot.png and uncomment -->
<!-- ![Meet2Bar](docs/screenshot.png) -->

## Why

OBSBOT Center is heavy, and if you want features like Face AE you end up keeping it running and routing video through its virtual camera. If you only need to set the camera up and get on with streaming, that's overkill. Meet2Bar sits in the menu bar and talks to the camera directly.

## Features

- **Face AE**, **Face Focus**, **HDR**
- **Framing**: off / auto (upper body)
- **FOV**: 86° / 78° / 65°, plus **zoom** 1.0x to 2.0x
- **Background**: off / green screen (blue, green, red, black, white) / blur (0 to 100) / replace
- **Image**: brightness, contrast, saturation, sharpness, with reset to camera defaults
- **White balance**: auto / daylight / fluorescent / tungsten
- **Anti-flicker**: off / 50Hz / 60Hz / auto
- **Auto-apply on plug-in**: remembers your settings and re-applies them when the camera connects
- **`meet2ctl` CLI** for scripts, Stream Deck, Streamer.bot and similar tools

## Performance vs OBSBOT Center

Meet2Bar does one job: it sends settings to the camera over USB, then sits idle. It never touches the video stream, so there's no extra encoding, no virtual camera and no added latency.

| | Meet2Bar | OBSBOT Center |
|---|---|---|
| App size | ~2 MB (incl. SDK) | [fill in] |
| RAM when idle | [fill in] | [fill in] |
| CPU when idle | ~0% | [fill in] |
| Virtual camera needed | No | Yes, for some features |
| Video goes through the app | No, apps read the camera directly | Yes, with virtual camera |
| Runs from | Menu bar | Full window app |

_Measured on an M-series Mac using Activity Monitor. PRs with numbers from other machines are welcome._

## Requirements

- Apple Silicon Mac, macOS 13+
- OBSBOT Meet 2
- Xcode Command Line Tools (`xcode-select --install`)
- **OBSBOT libdev SDK v2.1.0** (not included, see below)

## Get the SDK

The OBSBOT SDK is proprietary, so it isn't in this repo. Request/download it from OBSBOT's official SDK page, unzip it, and point `OBSBOT_SDK` at the folder:

```bash
export OBSBOT_SDK=~/Downloads/libdev_v2.1.0_8
```

## Build the menu bar app

```bash
git clone https://github.com/<your-username>/meet2bar.git
cd meet2bar
./build.sh
```

This builds `Meet2Bar.app`, bundles the SDK dylib inside it, ad-hoc signs it and launches it. Look for the aperture icon in the menu bar. Drag `Meet2Bar.app` into `/Applications` and add it to Login Items if you want it on every boot.

## Build the CLI

```bash
cd cli
./build.sh
./meet2ctl status
./meet2ctl faceae on
./meet2ctl facefocus off
```

Exit codes: `0` ok, `1` bad usage, `2` no camera found, `3` camera rejected the command.

## Notes

- Tested on the Meet 2 only. Other OBSBOT models may partly work since the SDK is shared, but they're untested.
- Settings are stored in macOS user defaults.
- Not affiliated with or endorsed by OBSBOT.

## License

MIT for the code in this repo. The OBSBOT SDK is covered by OBSBOT's own terms.
