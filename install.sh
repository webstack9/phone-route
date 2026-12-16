#!/bin/bash
# Install phone-route for your user (no sudo), then offer the one-time root part.
#   bash install.sh            user part, then asks to run root/install.sh with sudo
#   bash install.sh --no-root  user part only (phone-net, proxy, window; no per-app routing)
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "Run as your normal user, not with sudo."; exit 1; }
here=$(dirname "$(readlink -f "$0")")
cfg=${XDG_CONFIG_HOME:-$HOME/.config}
bin=$HOME/.local/bin
units=$cfg/systemd/user
conf=$cfg/phone-route/config

for t in nmcli ip curl python3 systemctl notify-send; do
  command -v "$t" >/dev/null || { echo "Missing: $t"; exit 1; }
done
python3 -c 'import cairo, gi; gi.require_version("Gio", "2.0"); gi.require_version("Gtk", "3.0")' 2>/dev/null || {
  echo "Missing Python GObject, cairo or GTK 3."
  echo "Debian/Ubuntu/Pop!_OS: sudo apt install python3-gi python3-cairo gir1.2-gtk-3.0"
  exit 1
}

mkdir -p "$bin" "$units" "$(dirname "$conf")" "$cfg/autostart" "$HOME/.local/share/applications"
for f in net-applet phone-net phone-net-app phone-proxy; do
  chmod +x "$here/bin/$f"
  ln -sfn "$here/bin/$f" "$bin/$f"
done
cp "$here/systemd/phone.slice" "$here/systemd/phone-keep.service" "$here/systemd/phone-proxy.service" "$units/"
if [ ! -f "$conf" ]; then
  cp "$here/config.example" "$conf"
  echo "Created $conf"
  echo "  -> set PHONE_WIFI to your hotspot's connection name (nmcli connection show)."
fi

cat > "$cfg/autostart/net-applet.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Network applet (LAN + Wi-Fi)
Comment=Panel icon: LAN and Wi-Fi status, choose which apps use the Wi-Fi
Exec=$bin/net-applet
Icon=network-wired-symbolic
X-GNOME-Autostart-enabled=true
NoDisplay=true
DESKTOP

cat > "$HOME/.local/share/applications/phone-net.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Phone Internet
Comment=Use the phone hotspot for chosen apps; everything else stays on the cable
Exec=$bin/phone-net-app
Icon=network-wireless-hotspot-symbolic
Terminal=false
Categories=Network;
Keywords=hotspot;phone;proxy;wifi;
DESKTOP

systemctl --user daemon-reload
systemctl --user enable --now phone-keep.service phone-proxy.service
pgrep -u "$(id -u)" -f '/net-applet( |$)' >/dev/null || setsid "$bin/net-applet" >/dev/null 2>&1 </dev/null &
echo "User part installed. The panel icon starts now and at every login."

if [ "${1:-}" != "--no-root" ]; then
  echo
  echo "Per-app routing needs a one-time root setup (see root/install.sh for exactly what it adds)."
  read -r -p "Run it now with sudo? [y/N] " a
  case "$a" in [yY]*) sudo bash "$here/root/install.sh" ;; *) echo "Later: sudo bash $here/root/install.sh" ;; esac
fi
