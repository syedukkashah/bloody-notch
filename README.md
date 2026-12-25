<img src="assets/icon.svg" width="64" height="64" alt="">

# blotch

[![Written in Blood](https://img.shields.io/badge/written_in-Blood-8B0000)](https://github.com/anomalyco/blood)

Created in [T3 Code](https://t3.codes).

A desktop notch written in [Blood](https://github.com/anomalyco/blood), for the top of a Windows or Linux screen.

[![blotch showing agent limits, controlling Spotify and matching three wallpapers](docs/demo.webp)](docs/demo.mp4)

Click it for the [full-size video](docs/demo.mp4).

- It finds the AI agents you are signed in to by itself, and shows how much of their limits is used: Claude, Codex, Gemini, Cursor, Grok Bot, Grok and Muse.
- The pill shows one agent. Hover to see its limits and when they reset, and click another agent's icon to switch to it. The ring around each icon fills with its tightest limit, and turns red near the end.
- While Spotify is open, the card also shows the song and its cover, with previous, play/pause and next buttons.
- The pill and the card show how busy the processor and the graphics card are and how full the memory is. The card adds temperatures. With two graphics cards, it shows the busier one. On Windows, the processor's temperature comes from the PC's own sensor zone, which some PCs lack. On Linux, only some graphics drivers tell their load, mainly AMD's.
- It takes its colours from the desktop wallpaper and follows it when it changes.
- It shows over the desktop and hides while an app reaches the top of the screen, so it never covers browser tabs. To open the card over an app, rest the pointer on the middle of the top edge.
- When it starts, it greets you with a line that suits the time of day.
- A shortcut slides it away and back. On Windows, blotch asks for one the first time it runs. Its icon in the taskbar's notification area (under hidden icons at first) does the same with a click, and its menu can change the shortcut or quit. After quitting, the shortcut opens blotch again: a small `blotch.exe` stays behind to listen for it until you sign out.

## Looks

The button beside the card's `×` switches between two looks, and the choice is remembered in `%APPDATA%\blotch\settings.json`, or `~/.config/blotch/settings.json` on Linux:

- `{"look": "adaptive"}`, the default: solid, in the wallpaper's colours.
- `{"look": "glass"}`: blurs whatever is behind the notch. The blur needs "Transparency effects" switched on in Windows' settings. On Linux, glass is see-through without the blur.

The shortcut and the agent in the pill are kept there as well, for example `"shortcut": "Ctrl+Alt+B"` and `"agent": "Codex"`.

## Install on Windows

blotch runs on 64-bit Windows 10 and 11, on a processor with AVX2 (from about 2013 or later). In PowerShell:

```powershell
irm https://raw.githubusercontent.com/syedukkashah/blotch/master/install.ps1 | iex
```

This downloads the latest release into `%LOCALAPPDATA%\blotch`, starts it, and makes it start with Windows. It does not need an administrator. The first time it runs, blotch asks for a shortcut that shows and hides it.

- **Update:** blotch does this by itself, see [Updates](#updates).
- **Uninstall:** this keeps the settings in `%APPDATA%\blotch`.

  ```powershell
  powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\blotch\install.ps1" -Uninstall
  ```

### Build it yourself

The build tools take several gigabytes. A blotch you build does not update itself: quit it, then run `git pull` and `build.ps1` again.

1. Install Git, LLVM and Microsoft's C++ build tools. In PowerShell:

   ```powershell
   winget install Git.Git
   winget install LLVM.LLVM
   winget install Microsoft.VisualStudio.2022.BuildTools --override "--quiet --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
   ```

2. Install Blood 0.0.22, the language blotch is written in:

   ```powershell
   Invoke-WebRequest https://raw.githubusercontent.com/anomalyco/blood/HEAD/tools/install/install.ps1 -OutFile install-blood.ps1
   powershell -ExecutionPolicy Bypass -File install-blood.ps1 -Version 0.0.22
   ```

3. Open a new PowerShell window, so that it finds the new programs. Then download blotch, build it and start it:

   ```powershell
   git clone https://github.com/syedukkashah/blotch
   cd blotch
   powershell -ExecutionPolicy Bypass -File build.ps1
   .\blotch.exe
   ```

Keep the folder where it is: `blotch.exe` needs the `assets` folder beside it.

## Install on Linux

blotch needs an x86-64 processor with AVX2 (from about 2013 or later), a Vulkan driver, and a system about as new as Ubuntu 24.04, Fedora 40 or Debian 13.

```sh
curl -fsSL https://raw.githubusercontent.com/syedukkashah/blotch/master/install.sh | sh
```

This downloads the latest release into `~/.local/share/blotch`, starts it, and makes it start with the desktop. It does not need root.

- **Shortcut:** let the desktop run `~/.local/bin/blotch --toggle`. On GNOME the installer offers to set that up.
- **Sway and Hyprland:** they do not start programs by themselves, so the installer prints the line to add to their settings.
- **Update:** blotch does this by itself, see [Updates](#updates).
- **Uninstall:** this keeps the settings in `~/.config/blotch`.

  ```sh
  curl -fsSL https://raw.githubusercontent.com/syedukkashah/blotch/master/install.sh | sh -s -- --uninstall
  ```

To build it yourself instead, clone it. The installer then builds blotch first. It installs any packages that are missing with `apt`, `dnf` or `pacman`, and puts the graphics library into `/usr/local`, so it asks for your password:

```sh
git clone https://github.com/syedukkashah/blotch && cd blotch && ./install.sh
```

On KDE, Sway, Hyprland and other desktops with layer-shell, blotch is a panel between the wallpaper and the apps. On GNOME and on X11 it asks the window manager for the same place. There is no notification-area icon on Linux.

## Updates

An installed blotch asks GitHub for a newer release when it starts and every six hours. It downloads the release, compares its checksum, replaces itself and starts again, which takes a few seconds. Releases up to `v1.0.1` cannot do this yet, so run the install command once more to move on from them.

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

## Run the tests

`blood test --engine native` on Windows, and `./build.sh test` on Linux.

`build.ps1` can also use portable build tools: a folder with an `env.ps1` that sets them up, in `D:\blood-tools` or wherever `BLOOD_TOOLS` points. Run that `env.ps1` before the tests too.

## How it works

- The song and cover come from Windows' media controls, and the buttons send Spotify the same messages as media keys. On Linux both go through MPRIS. Neither needs a Spotify login.
- `blotch.exe` loads its font and icons from the `assets` folder beside it. The agents' icons come from [CodexBar](https://github.com/steipete/CodexBar), under the licence in `assets/agents`. The font is [Inter](https://rsms.me/inter/), under the licence in `assets/inter`. On Linux the button icons come from [Material Icons](https://github.com/google/material-design-icons), under the licence in `assets/icons`.
