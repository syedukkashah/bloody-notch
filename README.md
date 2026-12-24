<img src="assets/icon.svg" width="64" height="64" alt="">

# blotch

[![Written in Blood](https://img.shields.io/badge/written_in-Blood-8B0000)](https://github.com/anomalyco/blood)

Created in [T3 Code](https://t3.codes).

A desktop notch written in [Blood](https://github.com/anomalyco/blood), for the top of a Windows or Linux screen.

- It finds the AI agents you are signed in to by itself, and shows how much of their limits is used: Claude, Codex, Gemini, Cursor, Grok Bot, Grok and Muse.
- The pill shows one agent. Hover to see its limits and when they reset, and click another agent's icon to switch to it. The ring around each icon fills with its tightest limit, and turns red near the end.
- While Spotify is open, the card also shows the song and its cover, with previous, play/pause and next buttons.
- It takes its colours from the desktop wallpaper and follows it when it changes.
- It shows over the desktop and hides while an app reaches the top of the screen, so it never covers browser tabs. To open the card over an app, rest the pointer on the middle of the top edge.
- When it starts, it greets you with a line that suits the time of day.
- A shortcut slides it away and back. On Windows, blotch asks for one the first time it runs. Its icon in the taskbar's notification area (under hidden icons at first) does the same with a click, and its menu can change the shortcut or quit.

## Looks

The button beside the card's `×` switches between two looks, and the choice is remembered in `%APPDATA%\blotch\settings.json`, or `~/.config/blotch/settings.json` on Linux:

- `{"look": "adaptive"}`, the default: solid, in the wallpaper's colours.
- `{"look": "glass"}`: blurs whatever is behind the notch. The blur needs "Transparency effects" switched on in Windows' settings. On Linux, glass is see-through without the blur.

The shortcut and the agent in the pill are kept there as well, for example `"shortcut": "Ctrl+Alt+B"` and `"agent": "Codex"`.

## Install on Linux

```sh
curl -fsSL https://raw.githubusercontent.com/syedukkashah/blotch/master/install.sh | sh
```

Or from a clone, which builds it first and names any packages that are missing:

```sh
git clone https://github.com/syedukkashah/blotch && cd blotch && ./install.sh
```

It needs an x86-64 processor with AVX2, a Vulkan driver, and a system about as new as Ubuntu 24.04, Fedora 40 or Debian 13. `install.sh --uninstall` removes it.

- On KDE, Sway, Hyprland and other desktops with layer-shell, blotch is a panel between the wallpaper and the apps. On GNOME and on X11 it asks the window manager for the same place.
- There is no notification-area icon on Linux. For a shortcut, let the desktop run `blotch --toggle`. On GNOME the installer offers to set that up.

## Where the limits come from

blotch asks every three minutes. It needs no setup and no passwords: it uses the login each agent already keeps on this computer, and sends it only to that agent's own service.

| Agent | Found through | Asked through |
| --- | --- | --- |
| Claude | Claude Code's login | Anthropic's usage endpoint |
| Codex | Codex's login with a ChatGPT account | ChatGPT's usage endpoint |
| Gemini | Antigravity's `agy` command, 1.5.22 or newer | `agy usage --json` |
| Cursor | the login of the Cursor app or its command line | cursor.com's usage endpoint |
| Grok Bot | the same Cursor login, if the plan includes it | cursor.com's Grok Bot endpoint |
| Grok | the Grok command's login | the Grok command's billing endpoint |
| Muse | the `muse` command, if it knows `muse usage` | `muse usage --json` |

The endpoints are undocumented, so a change on their side can break them. An agent that is not found, not signed in, or used with an API key is left out. When a login has expired, the card says which app to open to renew it.

## Build and run on Windows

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

- The song and cover come from Windows' media controls, and the buttons send Spotify the same messages as media keys. On Linux both go through MPRIS. Neither needs a Spotify login.
- `blotch.exe` loads its font and icons from the `assets` folder beside it. The agents' icons come from [CodexBar](https://github.com/steipete/CodexBar), under the licence in `assets/agents`. The font is [Inter](https://rsms.me/inter/), under the licence in `assets/inter`. On Linux the button icons come from [Material Icons](https://github.com/google/material-design-icons), under the licence in `assets/icons`.
