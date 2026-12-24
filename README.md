<img src="assets/icon.svg" width="64" height="64" alt="">

# blotch

[![Written in Blood](https://img.shields.io/badge/written_in-Blood-8B0000)](https://github.com/anomalyco/blood)

Created in [T3 Code](https://t3.codes).

A desktop notch written in [Blood](https://github.com/anomalyco/blood), for the top of a Windows screen.

- The pill shows how much of your 5-hour Claude limit is used. Hover to see both limits and when they reset.
- While Spotify is open, the card also shows the song and its cover, with previous, play/pause and next buttons.
- It takes its colours from the desktop wallpaper and follows it when it changes.
- It shows over the desktop and hides while an app reaches the top of the screen, so it never covers browser tabs. To open the card over an app, rest the pointer on the middle of the top edge.

## Looks

The button beside the card's `×` switches between two looks, and the choice is remembered in `%APPDATA%\blotch\settings.json`:

- `{"look": "adaptive"}`, the default: solid, in the wallpaper's colours.
- `{"look": "glass"}`: blurs whatever is behind the notch. The blur needs "Transparency effects" switched on in Windows' settings.

## Build and run

```powershell
powershell -ExecutionPolicy Bypass -File build.ps1
.\blotch.exe
```

`build.ps1` expects Blood 0.0.22 and its build tools in `D:\blood-tools`, or in the folder named by `BLOOD_TOOLS`.

To run the tests:

```powershell
. D:\blood-tools\env.ps1
blood test --engine native
```

## How it works

- Limits come from an undocumented Anthropic endpoint, using the login Claude Code keeps on this PC. If that login has expired, open Claude Code to renew it.
- The song and cover come from Windows' media controls, and the buttons send Spotify the same messages as media keys. Neither needs a Spotify login.
- `blotch.exe` loads its font and icon from the `assets` folder beside it. The font is [Inter](https://rsms.me/inter/), under the licence in `assets/inter`.
