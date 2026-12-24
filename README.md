<img src="assets/icon.svg" width="64" height="64" alt="">

# bloody-notch

Created in [T3 Code](https://t3.codes).

A notch for the top of a Windows screen, written in [Blood](https://github.com/anomalyco/blood).

- The pill shows how much of your 5-hour Claude limit is used. Hover to see both limits and when they reset.
- While Spotify is open, the card also shows the track with previous, play/pause and next buttons.

## Build and run

```powershell
powershell -ExecutionPolicy Bypass -File build.ps1
.\notch.exe
```

`build.ps1` expects Blood 0.0.22 and its build tools in `D:\blood-tools`, or in the folder named by `BLOOD_TOOLS`.

To run the tests:

```powershell
. D:\blood-tools\env.ps1
blood test --engine native
```

## How it works

- Limits come from an undocumented Anthropic endpoint, using the login Claude Code keeps on this PC. If that login has expired, open Claude Code to renew it.
- Spotify is controlled through its window, so it needs no Spotify login.
