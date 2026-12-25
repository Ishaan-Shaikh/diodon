#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
build_dir="${BUILD_DIR:-$repo_root/builddir}"
dist_dir="${DIST_DIR:-$repo_root/dist}"

if [ ! -f "$build_dir/meson-info/intro-projectinfo.json" ]; then
    echo "Meson build directory not found or not configured: $build_dir" >&2
    exit 1
fi

version="$(meson introspect "$build_dir" --projectinfo |
    python3 -c 'import json, sys; print(json.load(sys.stdin)["version"])')"
if [ -n "${DEB_VERSION:-}" ]; then
    deb_version="$DEB_VERSION"
elif [ -n "${UBUNTU_VERSION:-}" ]; then
    deb_version="${version}+cinnamon3-1~ubuntu${UBUNTU_VERSION}"
else
    deb_version="${version}+cinnamon3-1"
fi
arch="$(dpkg --print-architecture)"

if dpkg-query -W -f='${Status}' libpeas-1.0-1 2>/dev/null |
    grep -q 'install ok installed'; then
    libpeas_dep="libpeas-1.0-1"
else
    libpeas_dep="libpeas-1.0-0"
fi

stage_dir="$(mktemp -d)"
trap 'rm -rf "$stage_dir"' EXIT
chmod 0755 "$stage_dir"

mkdir -p "$dist_dir"
DESTDIR="$stage_dir" ninja -C "$build_dir" install

install -d -m 0755 "$stage_dir/DEBIAN"

installed_size="$(du -sk --exclude=DEBIAN "$stage_dir" | cut -f1)"
cat > "$stage_dir/DEBIAN/control" <<EOF
Package: diodon
Version: ${deb_version}
Section: utils
Priority: optional
Architecture: ${arch}
Maintainer: Ishaan Shaikh <ishaanren273@gmail.com>
Installed-Size: ${installed_size}
Depends: libc6, libglib2.0-0 | libglib2.0-0t64, libgtk-3-0 | libgtk-3-0t64, ${libpeas_dep}, libx11-6, libxtst6, libzeitgeist-2.0-0, libayatana-appindicator3-1
Provides: libdiodon0 (= ${deb_version}), gir1.2-diodon-1.0 (= ${deb_version})
Conflicts: libdiodon0, gir1.2-diodon-1.0, diodon-dev
Replaces: libdiodon0, gir1.2-diodon-1.0, diodon-dev
Description: lightweight GTK+ clipboard manager
 Diodon is a lightweight clipboard manager for Linux written in Vala.
 It integrates with the system tray and stores clipboard history using
 Zeitgeist. This build includes Cinnamon Wayland automatic paste support.
Homepage: https://github.com/Ishaan-Shaikh/diodon
EOF

cat > "$stage_dir/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e

if [ "$1" = "configure" ]; then
    if command -v glib-compile-schemas >/dev/null 2>&1; then
        glib-compile-schemas /usr/share/glib-2.0/schemas || true
    fi
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -q -t /usr/share/icons/hicolor || true
    fi
    ldconfig
fi

exit 0
EOF

cat > "$stage_dir/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e

if [ "$1" = "remove" ] || [ "$1" = "purge" ]; then
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -q -t /usr/share/icons/hicolor || true
    fi
    if command -v glib-compile-schemas >/dev/null 2>&1; then
        glib-compile-schemas /usr/share/glib-2.0/schemas || true
    fi
fi

exit 0
EOF

printf '/etc/xdg/autostart/diodon-autostart.desktop\n' > "$stage_dir/DEBIAN/conffiles"

chmod 0755 "$stage_dir/DEBIAN/postinst" "$stage_dir/DEBIAN/postrm"

output="${dist_dir}/diodon_${deb_version}_${arch}.deb"
dpkg-deb --build --root-owner-group "$stage_dir" "$output"
echo "Built $output"
