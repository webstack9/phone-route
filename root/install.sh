#!/bin/bash
# One-time root setup for app routing (the applet's "use Wi-Fi" options).
# Run:  sudo bash root/install.sh      (install.sh in the top folder offers to run it)
# It installs, all owned by root:
#   /usr/local/sbin/app-route                      the helper (routing rules, firewall marks)
#   /etc/phone-route/keep-on-cable                 addresses that always stay on the cable (kept if it exists)
#   /etc/systemd/system/app-route.service          sets the rules up at every boot
#   /etc/NetworkManager/dispatcher.d/90-app-route  keeps the Wi-Fi route table current
#   /etc/sudoers.d/app-route                       lets YOUR user run only that helper without a password
# Undo everything with:  sudo bash root/uninstall.sh
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Run with sudo."; exit 1; }
user=${SUDO_USER:?run with sudo from your own account}
here=$(dirname "$(readlink -f "$0")")
for t in nft ip nmcli visudo getent; do
  command -v "$t" >/dev/null || { echo "Missing: $t"; exit 1; }
done

install -o root -g root -m 755 "$here/app-route" /usr/local/sbin/app-route
if [ ! -f /etc/phone-route/keep-on-cable ]; then
  install -o root -g root -m 644 -D "$here/keep-on-cable" /etc/phone-route/keep-on-cable
fi

cat > /etc/systemd/system/app-route.service <<'UNIT'
[Unit]
Description=App routing: chosen apps over Wi-Fi, the rest over the cable
After=network-pre.target nftables.service
Wants=network-pre.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/app-route boot

[Install]
WantedBy=multi-user.target
UNIT

cat > /etc/NetworkManager/dispatcher.d/90-app-route <<'DISP'
#!/bin/sh
# Keep app-route's Wi-Fi table in step with the Wi-Fi.
exec /usr/local/sbin/app-route sync
DISP
chown root:root /etc/NetworkManager/dispatcher.d/90-app-route
chmod 755 /etc/NetworkManager/dispatcher.d/90-app-route

tmp=$(mktemp)
echo "$user ALL=(root) NOPASSWD: /usr/local/sbin/app-route" > "$tmp"
visudo -cf "$tmp" >/dev/null
install -o root -g root -m 440 "$tmp" /etc/sudoers.d/app-route
rm -f "$tmp"

systemctl daemon-reload
systemctl enable --now app-route.service
/usr/local/sbin/app-route reload
echo "Done. App routing is installed."
/usr/local/sbin/app-route status
