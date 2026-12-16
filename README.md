# phone-route

Send **chosen apps** through your phone's hotspot (over Wi-Fi) while everything else
on your Linux computer keeps using the cable. Switch any time from a panel icon: things
that are already running, such as a long download, a video call or an SSH or Claude Code
session, are never cut.

Typical use: the home or office cable is slow but always on, and the phone's 5G is
fast. Put the browser or a big download on the phone, and keep the rest on the cable.

## What you get

- **Panel icon** (`net-applet`, a StatusNotifierItem tray icon) showing the cable and the Wi-Fi:

  | Icon | Means |
  |---|---|
  | Phone | Wi-Fi is on your phone hotspot |
  | Wi-Fi fan | Wi-Fi is on another network |
  | Faded, crossed out | No Wi-Fi |
  | Blue dot | Some apps use the Wi-Fi |
  | All blue | All apps use the Wi-Fi |
  | Red dot | The cable is not connected |

  Its menu shows:
  - the LAN and Wi-Fi status;
  - **All apps use the cable** / **All apps use the Wi-Fi**;
  - **Apps on Wi-Fi**: tick an app to send it over the Wi-Fi (remembered, also for new windows and after restarts);
  - the Wi-Fi network choice, a speed test and the Phone Internet window.
- **Keep-on-cable list** (`/etc/phone-route/keep-on-cable`): addresses that never move to
  the Wi-Fi, even in "all apps" mode. By default this is Claude / Anthropic, so Claude Code keeps
  its connection.
- **Phone Internet window** (`phone-net-app`): turn phone internet on or off, open a
  separate Chrome that goes through the phone, download a link through the phone,
  and compare speeds.
- **`phone-net`** command:
  - `phone-net on` / `off` / `status`
  - `phone-net run CMD...`: run one command through the Wi-Fi, e.g. `phone-net run git clone ...`
  - `phone-net get URL`: download a file into `~/Downloads` through the Wi-Fi
  - `phone-net chrome`
  - `phone-net speed`
- **`phone-proxy`**: a small local SOCKS5 + HTTP proxy on `127.0.0.1:1080` that sends
  everything out through the Wi-Fi. Any app with proxy settings can use it, even without the root part.

## How it works

The cable stays the main route the whole time. NetworkManager already gives wired a lower metric
than Wi-Fi, and phone-route doesn't change that.

- **Per-app routing** (needs the one-time root setup):
  - Ticked apps are moved, with no root needed, into the systemd user slice `phone.slice`.
  - An nftables rule (`table inet approute`) marks every **new** connection from that slice.
    In "all apps" mode it marks every new connection of your user instead.
  - Marked traffic uses routing table 200, which holds a copy of the Wi-Fi's routes kept current by
    a NetworkManager dispatcher hook, and is masqueraded to the Wi-Fi address.
  - Local, LAN, Docker and VPN (e.g. Tailscale) addresses still use the normal routes.
  - If the Wi-Fi is down, marked traffic simply uses the cable.
- **The proxy** binds its outgoing sockets to the Wi-Fi device with `SO_BINDTODEVICE`
  (no root needed on Linux 5.7 and newer).
- **Only new connections change way.** That is why switching never breaks anything that is
  already running.

## Requirements

- Linux with NetworkManager, systemd (cgroup v2), nftables and `iproute2`
- A wired connection **and** a Wi-Fi card
- Python 3 with GObject, cairo and GTK 3.
  On Debian, Ubuntu and Pop!_OS: `sudo apt install python3-gi python3-cairo gir1.2-gtk-3.0 libnotify-bin`
- A panel with StatusNotifierItem tray support: COSMIC, KDE Plasma, XFCE, or GNOME with
  the AppIndicator extension.

Tested only on Pop!_OS 26.04 with COSMIC, on one laptop. Reports and fixes from other setups are welcome.

## Install

```bash
git clone https://github.com/webstack9/phone-route.git ~/phone-route
bash ~/phone-route/install.sh
```

The user part needs no sudo:
- it links the commands into `~/.local/bin`;
- it adds the user units `phone.slice`, `phone-keep.service` and `phone-proxy.service`, the
  autostart entry for the panel icon and the "Phone Internet" launcher;
- it creates `~/.config/phone-route/config`.

Then it asks to run the root part (`root/install.sh`, with sudo). That part installs:
- `/usr/local/sbin/app-route`;
- `/etc/phone-route/keep-on-cable`;
- a boot service and a NetworkManager dispatcher hook;
- a sudo rule that lets **only your user** run **only** `/usr/local/sbin/app-route` without a
  password, so the panel icon can switch routes.

Read `root/install.sh` before you run it.

Then set your hotspot's name in `~/.config/phone-route/config`:

```sh
PHONE_WIFI="My Phone"   # NetworkManager connection name (nmcli connection show)
HOME_WIFI=              # optional: the Wi-Fi to go back to
```

Join the hotspot once by hand, so NetworkManager has its password saved.

## Notes and limits

- **One Wi-Fi network at a time.** A normal Wi-Fi card joins one network at a time.
  So "phone on Wi-Fi + home network on cable" works, but "phone + home Wi-Fi" at the same
  time needs a second Wi-Fi adapter or USB tethering.
- Apps started from a terminal belong to the terminal's group, so ticking "Terminal" moves
  everything started from it. For a single command, use `phone-net run CMD`.
- An app moves when you tick it, but its open connections finish on the old network. Reload
  the page or restart the download to switch it.
- After editing `/etc/phone-route/keep-on-cable`, run `sudo app-route reload`. Host names are
  looked up at that moment.
- IPv6 goes over the Wi-Fi only if the hotspot gives IPv6. Otherwise apps fall back to IPv4.

## Uninstall

```bash
bash ~/phone-route/uninstall.sh           # user part (add --purge to delete settings too)
sudo bash ~/phone-route/root/uninstall.sh # root part, routing back to normal
```

## License

MIT, see [LICENSE](LICENSE).
