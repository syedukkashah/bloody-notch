#!/bin/sh
# Builds blotch for Linux (x86-64) into dist/. Blood and the graphics library are downloaded into
# .tools/ the first time, and missing system packages are installed.
set -eu
cd "$(dirname "$0")"

BLOOD=0.0.22
BLOOD_SUM=f2189452575967f00d754e8a9c67dc6a915f9d8e8110b65514dcf52547e20b7b
WGPU=29.0.1.1
WGPU_SUM=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a
tools="$PWD/.tools"

# Downloads $1 to $2 and stops unless its SHA-256 is $3.
fetch() {
    [ -f "$2" ] || { echo "Downloading $1"; curl -fsSL --proto '=https' -o "$2.part" "$1"; mv "$2.part" "$2"; }
    echo "$3  $2" | sha256sum -c --quiet - || { rm -f "$2"; echo "$2 is not the file that was expected." >&2; exit 1; }
}

as_root=
[ "$(id -u)" = 0 ] || as_root=sudo

# Blood's window library uses #embed, which clang has had since version 19. Ubuntu 24.04 still calls
# version 18 `clang`, so each one is tried rather than trusted by name.
can_embed() {
    "$1" --version 2>/dev/null | grep -q clang || return 1
    printf '#ifndef __has_embed\n#error too old\n#endif\n' | "$1" -E -x c - >/dev/null 2>&1
}
find_clang() {
    clang=
    for name in "${CC:-}" clang clang-22 clang-21 clang-20 clang-19; do
        if [ -n "$name" ] && can_embed "$name"; then clang=$(command -v "$name"); break; fi
    done
}

have() {
    case "$1" in
        clang-19-or-newer) [ -n "$clang" ] ;;
        curl | unzip | pkg-config) command -v "$1" ;;
        *) pkg-config --exists "$1" ;;
    esac >/dev/null 2>&1
}

install=
if command -v apt-get >/dev/null; then install="apt-get install"
elif command -v dnf >/dev/null; then install="dnf install"
elif command -v pacman >/dev/null; then install="pacman -S --needed"
fi

# Lists what the system lacks in $missing, and the packages that have it in $packages. The columns
# are what is looked for, then its package on Debian and Ubuntu, on Fedora, and on Arch.
find_missing() {
    missing= packages=
    find_clang
    while read -r need debian fedora arch; do
        if have "$need"; then continue; fi
        missing="$missing $need"
        case "$install" in
            apt-get*) packages="$packages $debian" ;;
            dnf*) packages="$packages $fedora" ;;
            pacman*) packages="$packages $arch" ;;
        esac
    done <<EOF
clang-19-or-newer clang-19 clang clang
curl curl curl curl
unzip unzip unzip unzip
pkg-config pkg-config pkgconf pkgconf
wayland-client libwayland-dev wayland-devel wayland
xkbcommon libxkbcommon-dev libxkbcommon-devel libxkbcommon
xcb libxcb1-dev libxcb-devel libxcb
xcb-randr libxcb-randr0-dev libxcb-devel libxcb
harfbuzz libharfbuzz-dev harfbuzz-devel harfbuzz
fontconfig libfontconfig-dev fontconfig-devel fontconfig
freetype2 libfreetype-dev freetype-devel freetype2
dbus-1 libdbus-1-dev dbus-devel dbus
sqlite3 libsqlite3-dev sqlite-devel sqlite
EOF
}

find_missing
if [ -n "$missing" ]; then
    echo "Missing:$missing" >&2
    [ -n "$install" ] || { echo "Install these with their development files, then run this again." >&2; exit 1; }
    # Without a terminal there is nobody to give a password or to agree.
    [ -t 0 ] || { echo "Install with: ${as_root:+$as_root }$install$packages" >&2; exit 1; }
    echo "Installing$packages, which may need your password."
    # Old package lists name files that are gone. One broken source must not stop the others.
    if [ "$install" = "apt-get install" ]; then $as_root apt-get update -qq || true; fi
    $as_root $install $packages
    find_missing
    [ -z "$missing" ] || { echo "$(command -v pkg-config || echo pkg-config) still does not find:$missing" >&2; exit 1; }
fi

mkdir -p "$tools/blood" "$tools/wgpu"
fetch "https://github.com/anomalyco/blood/releases/download/v$BLOOD/blood-$BLOOD-linux-x86_64.tar.gz" "$tools/blood-$BLOOD.tar.gz" $BLOOD_SUM
fetch "https://github.com/gfx-rs/wgpu-native/releases/download/v$WGPU/wgpu-linux-x86_64-release.zip" "$tools/wgpu-$WGPU.zip" $WGPU_SUM
[ -x "$tools/blood/blood" ] || tar -xzf "$tools/blood-$BLOOD.tar.gz" -C "$tools/blood"
[ -d "$tools/wgpu/lib" ] || unzip -qo "$tools/wgpu-$WGPU.zip" -d "$tools/wgpu"

# Blood accepts the graphics library only from the system's own folders. A copy that is already
# there is left alone.
if [ ! -f /usr/local/include/webgpu/webgpu.h ] || ! ls /usr/local/lib/libwgpu_native.* >/dev/null 2>&1; then
    [ -z "$as_root" ] || echo "Installing wgpu-native $WGPU into /usr/local, which needs your password."
    header=$(find "$tools/wgpu" -name webgpu.h | head -n 1)
    $as_root install -Dm644 -t /usr/local/include/webgpu "$(dirname "$header")"/*.h
    # Only the static library, so that blotch carries it along.
    $as_root install -Dm644 -t /usr/local/lib "$tools/wgpu/lib/libwgpu_native.a"
fi

# Stands in for clang, because Blood 0.0.22 cannot build its own window library on Linux
# (github.com/anomalyco/blood/issues/229). That library lists what it links in inline assembly,
# which Blood forbids. Without __ELF__ it leaves the list out, and package.blood names them instead.
cat > "$tools/clang" <<EOF
#!/bin/sh
case "\$*" in */linux/*_linux.c*) set -- -U__ELF__ "\$@" ;; esac
exec "$clang" "\$@"
EOF
chmod +x "$tools/clang"

export BLOOD_CC="$tools/clang" PATH="$tools/blood:$PATH"
blood pkg fetch
if [ "${1:-}" = test ]; then exec blood test --engine native; fi
rm -rf dist
mkdir -p dist
blood build blotch.main -o dist/blotch
cp -r assets dist/
echo "Built dist/blotch"
