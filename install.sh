#!/bin/sh
# Installs blotch on Linux for the current user and starts it with the desktop.
#
#   curl -fsSL https://raw.githubusercontent.com/syedukkashah/blotch/master/install.sh | sh
#
# Run from a clone, it builds blotch instead of downloading it. `install.sh --uninstall` removes it.
# blotch itself runs `install.sh --update v1.2.3` when that version is released.
set -eu

release=https://github.com/syedukkashah/blotch/releases/latest/download
name=blotch-linux-x86_64.tar.gz
data="${XDG_DATA_HOME:-$HOME/.local/share}"
config="${XDG_CONFIG_HOME:-$HOME/.config}"
home="$data/blotch"
bin="$HOME/.local/bin"
keys=org.gnome.settings-daemon.plugins.media-keys
key_path=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/blotch/

fail() { echo "$1" >&2; exit 1; }

stop() { pkill -x blotch 2>/dev/null || true; }

update=
if [ "${1:-}" = --update ]; then
    update=${2:?}
    release=https://github.com/syedukkashah/blotch/releases/download/$update
fi

if [ "${1:-}" = --uninstall ]; then
    stop
    rm -rf "$home"
    rm -f "$bin/blotch" "$config/autostart/blotch.desktop" "$data/applications/blotch.desktop" "$data/icons/hicolor/scalable/apps/blotch.svg"
    echo "Removed blotch. Its settings are still in $config/blotch."
    exit 0
fi

[ "$(uname -m)" = x86_64 ] || fail "blotch runs on x86-64 only."
grep -q avx2 /proc/cpuinfo || fail "blotch needs a processor with AVX2, so one from about 2013 or later."

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
here=$(dirname "$0")
if [ -f "$here/build.sh" ] && [ -f "$here/main.blood" ]; then
    sh "$here/build.sh"
    cp -r "$here/dist" "$work/blotch"
else
    echo "Downloading blotch"
    curl -fsSL --proto '=https' -o "$work/$name" "$release/$name" || fail "There is no download yet. Clone the repository and run ./install.sh there."
    curl -fsSL --proto '=https' -o "$work/$name.sha256" "$release/$name.sha256"
    (cd "$work" && sha256sum -c --quiet "$name.sha256") || fail "The download is damaged."
    tar -xzf "$work/$name" -C "$work"
fi

lacking=$(ldd "$work/blotch/blotch" 2>&1 | grep 'not found' || true)
[ -z "$lacking" ] || fail "This system lacks something blotch needs (it is built on Ubuntu 24.04):
$lacking"

if [ -n "$update" ]; then
    # Without this check, a wrongly packed release would be installed again and again.
    [ "$(cat "$work/blotch/version.txt")" = "$update" ] || fail "The download is not $update."
    # The new files are complete before they take the place of the old ones.
    rm -rf "$home.new" "$home.old"
    # blotch reads this when it starts, so that it does not try again and again if this fails.
    echo "$update" > "$home/tried.txt"
    cp -r "$work/blotch" "$home.new"
    running=
    if pgrep -x blotch >/dev/null; then running=yes; fi
    stop
    mv "$home" "$home.old"
    mv "$home.new" "$home"
    rm -rf "$home.old"
    # Not when the user quit it in the meantime.
    [ -z "$running" ] || nohup "$home/blotch" >/dev/null 2>&1 &
    exit 0
fi

stop
rm -rf "$home"
mkdir -p "$home" "$bin" "$config/autostart" "$data/applications" "$data/icons/hicolor/scalable/apps"
cp -r "$work/blotch/." "$home/"
ln -sf "$home/blotch" "$bin/blotch"
cp "$home/assets/icon.svg" "$data/icons/hicolor/scalable/apps/blotch.svg"
cat > "$data/applications/blotch.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=blotch
Comment=A desktop notch with Claude limits and Spotify
Exec="$home/blotch"
Icon=blotch
Categories=Utility;
EOF
cp "$data/applications/blotch.desktop" "$config/autostart/blotch.desktop"
echo "Installed blotch in $home. It starts with your desktop."

# Apps cannot claim shortcuts on Wayland, so the desktop has to run `blotch --toggle`.
case "${XDG_CURRENT_DESKTOP:-}" in
    *GNOME*)
        # Read from the terminal, because the script itself may be coming in through a pipe.
        if (: < /dev/tty) 2>/dev/null; then
            printf 'Shortcut that shows and hides blotch, for example <Ctrl><Alt>b (empty for none): '
            read -r shortcut < /dev/tty || shortcut=
            if [ -n "$shortcut" ]; then
                list=$(gsettings get $keys custom-keybindings)
                case "$list" in
                    *"$key_path"*) ;;
                    *"['"*) gsettings set $keys custom-keybindings "${list%]}, '$key_path']" ;;
                    *) gsettings set $keys custom-keybindings "['$key_path']" ;;
                esac
                gsettings set "$keys.custom-keybinding:$key_path" name blotch
                gsettings set "$keys.custom-keybinding:$key_path" command "$home/blotch --toggle"
                gsettings set "$keys.custom-keybinding:$key_path" binding "$shortcut"
            fi
        fi ;;
    *) echo "For a shortcut, have your desktop's keyboard settings run: $home/blotch --toggle" ;;
esac
case "${XDG_CURRENT_DESKTOP:-}" in
    *sway* | *Hyprland*) echo "Your desktop has no autostart folder. Add this to its settings: exec $home/blotch" ;;
esac

if [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
    nohup "$home/blotch" >/dev/null 2>&1 &
fi
