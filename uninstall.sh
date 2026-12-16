#!/bin/bash
# Remove the user part of phone-route. Your settings file is kept unless you add --purge.
# The root part is removed separately:  sudo bash root/uninstall.sh
set -uo pipefail
cfg=${XDG_CONFIG_HOME:-$HOME/.config}
systemctl --user disable --now phone-proxy.service phone-keep.service 2>/dev/null
pkill -u "$(id -u)" -f '/net-applet( |$)' 2>/dev/null
for f in net-applet phone-net phone-net-app phone-proxy; do rm -f "$HOME/.local/bin/$f"; done
rm -f "$cfg/systemd/user/phone.slice" "$cfg/systemd/user/phone-keep.service" \
      "$cfg/systemd/user/phone-proxy.service" "$cfg/autostart/net-applet.desktop" \
      "$HOME/.local/share/applications/phone-net.desktop"
systemctl --user daemon-reload
[ "${1:-}" = "--purge" ] && rm -rf "$cfg/phone-route" "$cfg/app-route"
echo "User part removed. For the root part: sudo bash $(dirname "$(readlink -f "$0")")/root/uninstall.sh"
