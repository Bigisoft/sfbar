#!/bin/sh
# Run as root on the phone (devel-su). Argument: private staging directory
# (default /tmp/sfbar) with sfbar-apply.sh, compositor-block.qml, home-block.qml,
# TopBarSettings.qml and sfbar.json, owned by defaultuser or root and not
# writable by group or others. Patches the home screen and restarts it, which
# closes open apps.
set -e
S=${1:-/tmp/sfbar}
owner_ok() { o=$(stat -c %U "$1"); [ "$o" = defaultuser ] || [ "$o" = root ]; }
no_gw() { [ $(( 0$(stat -c %a "$1") & 022 )) -eq 0 ]; }
if [ -L "$S" ] || [ ! -d "$S" ] || ! owner_ok "$S" || ! no_gw "$S"; then
  echo "refusing $S: not a private directory"; exit 1
fi
P=$(mktemp -d /root/sfbar.XXXXXX)
trap 'rm -rf "$P"' EXIT
for f in sfbar-apply.sh compositor-block.qml home-block.qml TopBarSettings.qml sfbar.json; do
  cp -P "$S/$f" "$P/$f"
  if [ -L "$P/$f" ] || [ ! -f "$P/$f" ]; then echo "refusing $S/$f"; exit 1; fi
done
install -d -m 755 /usr/share/sfbar
install -m 755 "$P/sfbar-apply.sh" /usr/local/sbin/sfbar-apply
install -m 644 "$P/compositor-block.qml" /usr/share/sfbar/compositor-block.qml
install -m 644 "$P/home-block.qml" /usr/share/sfbar/home-block.qml
install -m 644 "$P/TopBarSettings.qml" /usr/share/sfbar/TopBarSettings.qml
install -m 644 "$P/sfbar.json" /usr/share/jolla-settings/entries/sfbar.json
# a changed block replaces an older patch
/usr/local/sbin/sfbar-apply restore >/dev/null 2>&1 || true
/usr/local/sbin/sfbar-apply
rm -rf "$S"
echo "restarting the home screen"
su defaultuser -s /bin/sh -c "XDG_RUNTIME_DIR=/run/user/100000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/100000/dbus/user_bus_socket systemctl --user restart lipstick"
echo installed
# Uninstall (as root): sfbar-apply restore; rm -r /usr/share/sfbar /usr/local/sbin/sfbar-apply
#   /usr/share/jolla-settings/entries/sfbar.json; then restart the home screen.
