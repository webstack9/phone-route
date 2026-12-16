#!/bin/bash
# Removes everything root/install.sh added and puts routing back to normal.
# Run:  sudo bash root/uninstall.sh
set -uo pipefail
[ "$(id -u)" = 0 ] || { echo "Run with sudo."; exit 1; }
systemctl disable --now app-route.service 2>/dev/null
nft delete table inet approute 2>/dev/null
for v in -4 -6; do
  while ip $v rule del pref 5280 2>/dev/null; do :; done
  while ip $v rule del pref 5290 2>/dev/null; do :; done
  ip $v route flush table 200 2>/dev/null
done
rm -f /usr/local/sbin/app-route /etc/systemd/system/app-route.service \
      /etc/NetworkManager/dispatcher.d/90-app-route /etc/sudoers.d/app-route
rm -rf /run/app-route /etc/phone-route
systemctl daemon-reload
echo "App routing removed. Everything uses the normal routes again."
