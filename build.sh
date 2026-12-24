#!/bin/sh
# Builds blotch for Linux (x86-64) into dist/. Blood and the graphics library are downloaded into
# .tools/ the first time; the system packages have to be there already, and are named if they are not.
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

missing=
for lib in wayland-client xkbcommon xcb xcb-randr harfbuzz fontconfig freetype2 dbus-1 sqlite3; do
    pkg-config --exists "$lib" 2>/dev/null || missing="$missing $lib"
done
# Blood's window library uses #embed, which clang has had since version 19. Ubuntu 24.04 still calls
# version 18 `clang`, so each one is tried rather than trusted by name.
can_embed() {
    "$1" --version 2>/dev/null | grep -q clang || return 1
    printf '#ifndef __has_embed\n#error too old\n#endif\n' | "$1" -E -x c - >/dev/null 2>&1
}
clang=
for name in "${CC:-}" clang clang-22 clang-21 clang-20 clang-19; do
    if [ -n "$name" ] && can_embed "$name"; then clang=$(command -v "$name"); break; fi
done
[ -n "$clang" ] || missing="$missing clang-19-or-newer"
for tool in curl unzip; do command -v $tool >/dev/null || missing="$missing $tool"; done
if [ -n "$missing" ]; then
    echo "Missing:$missing" >&2
    echo "Debian and Ubuntu: sudo apt install clang-19 lld curl unzip pkg-config libwayland-dev libxkbcommon-dev libxcb1-dev libxcb-randr0-dev libharfbuzz-dev libfontconfig-dev libfreetype-dev libdbus-1-dev libsqlite3-dev" >&2
    echo "Fedora: sudo dnf install clang lld curl unzip pkgconf wayland-devel libxkbcommon-devel libxcb-devel harfbuzz-devel fontconfig-devel freetype-devel dbus-devel sqlite-devel" >&2
    echo "Arch: sudo pacman -S --needed clang lld curl unzip pkgconf wayland libxkbcommon libxcb harfbuzz fontconfig freetype2 dbus sqlite" >&2
    exit 1
fi

mkdir -p "$tools/blood" "$tools/wgpu"
fetch "https://github.com/anomalyco/blood/releases/download/v$BLOOD/blood-$BLOOD-linux-x86_64.tar.gz" "$tools/blood-$BLOOD.tar.gz" $BLOOD_SUM
fetch "https://github.com/gfx-rs/wgpu-native/releases/download/v$WGPU/wgpu-linux-x86_64-release.zip" "$tools/wgpu-$WGPU.zip" $WGPU_SUM
[ -x "$tools/blood/blood" ] || tar -xzf "$tools/blood-$BLOOD.tar.gz" -C "$tools/blood"
[ -d "$tools/wgpu/lib" ] || unzip -qo "$tools/wgpu-$WGPU.zip" -d "$tools/wgpu"

# Blood accepts the graphics library only from the system's own folders. A copy that is already
# there is left alone.
if [ ! -f /usr/local/include/webgpu/webgpu.h ] || ! ls /usr/local/lib/libwgpu_native.* >/dev/null 2>&1; then
    as_root=
    if [ "$(id -u)" != 0 ]; then
        as_root=sudo
        echo "Installing wgpu-native $WGPU into /usr/local, which needs your password."
    fi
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
