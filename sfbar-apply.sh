#!/bin/sh
# sfbar-apply: adds the top bar over apps, and a fading panel behind the
# home screen's top bar, to the Sailfish home screen (lipstick-jolla-home),
# or takes them out again.
#   sfbar-apply          patch the home screen files that are not patched (keeps the originals)
#   sfbar-apply check    exit 0 if both are patched
#   sfbar-apply restore  put the originals back
#   sfbar-apply retry    like no argument, but also on a home screen version the guard gave up on
#   sfbar-apply guard    run at boot by sfbar-guard.service, see below
# The home screen must be restarted afterwards to load the change.
#
# A patched file is built beside the real one and renamed over it only when
# it is complete, so the home screen never finds a half-written file. Files
# the patch does not fit are left alone. A patch that fits can still stop a
# changed home screen from starting, so every new patch is on trial until the
# home screen has started with it once: at the next boot the guard waits for
# it, and puts the originals back if it does not come up. That version is
# then not patched again until this package brings other blocks.
set -u
L=/usr/share/lipstick-jolla-home-qt5
C=$L/compositor.qml
H=$L/layers/HomeLayer.qml
S=$L/statusarea/StatusBar.qml
D=/usr/share/sfbar
P=$D/pending     # a patch on trial: the boot it was made in
F=$D/failed      # one line per home screen file version the guard gave up on
MARK_C="// sfbar: the top bar over apps"
MARK_H="// sfbar: fading panel behind the home screen"
FORCE=0
W=

has() { grep -q -e "$2" "$1" 2>/dev/null; }
lines() { awk 'END { print NR }' "$1"; }
boot() { cat /proc/sys/kernel/random/boot_id 2>/dev/null; }
# names a stock file together with the block that goes into it
key() { cat "$1" "$2" 2>/dev/null | sha256sum | cut -d' ' -f1; }
gave_up() { [ $FORCE = 0 ] && [ -f "$F" ] && grep -qxF -e "$1" "$F"; }
workdir() { [ -n "$W" ] || { W=$(mktemp -d) && trap 'rm -rf "$W"' EXIT; }; }

# what the blocks use: without one of these the home screen would not load at all
need() {
  if ! grep -q -e "$2" "$1" 2>/dev/null; then echo "$3: this home screen version is not supported (no '$2')"; return 1; fi
}
needs_common() {
  need "$1" '^import QtQuick 2\.\([4-9]\|[1-9][0-9]\)' "$2" || return 1
  need "$S" '^ *property [A-Za-z]* *baseY:' "$2" || return 1
  need "$S" '^ *property [A-Za-z]* *backgroundVisible:' "$2" || return 1
  if [ ! -f /usr/lib64/qt5/qml/QtGraphicalEffects/qmldir ] && [ ! -f /usr/lib/qt5/qml/QtGraphicalEffects/qmldir ]; then
    echo "$2: QtGraphicalEffects is not installed (package qt5-qtgraphicaleffects)"; return 1
  fi
}

# copy file $1 to $5 with block file $3 put before (b) or after (a) the line that equals $2 (exactly once)
insert() {
  [ "$(grep -cxF -e "$2" "$1")" = 1 ] || return 1
  awk -v pat="$2" -v blk="$3" -v where="$4" '
    function dump() { while ((getline l < blk) > 0) print l; close(blk) }
    $0 == pat && where == "b" { dump() }
    { print }
    $0 == pat && where == "a" { dump() }
  ' "$1" > "$5"
}

# put file $1 in the place of $2 in one step: a copy beside it takes its owner and mode, then a rename
put() {
  t=$(mktemp "$2.sfbar.XXXXXX") || return 1
  if cp -p "$2" "$t" && cat "$1" > "$t" && [ "$(lines "$t")" = "$(lines "$1")" ] && mv -f "$t" "$2"; then
    restorecon "$2" 2>/dev/null
    return 0
  fi
  rm -f "$t"; return 1
}

# keep the stock file $1 as $2
keep() { cp -p "$1" "$2.new" && mv -f "$2.new" "$2"; }

patch_compositor() {
  has "$C" "$MARK_C" && return 0
  B=$D/compositor-block.qml
  need "$C" '^import Nemo.Configuration 1' compositor || return 1
  needs_common "$C" compositor || return 1
  need "$S" '^ *property [A-Za-z]* *updatesEnabled:' compositor || return 1
  for id in appLayerItem lockScreenLayerItem alarmLayerItem cameraLayerItem; do
    need "$C" "^ *id: $id\$" compositor || return 1
  done
  for w in homeVisible topmostWindowRequestsGesturesDisabled topmostWindowAngle; do
    need "$C" "$w" compositor || return 1
  done
  if gave_up "$(key "$C" "$B")"; then
    echo "compositor: the home screen did not start with the top bar on this version: left alone ('sfbar-apply retry' tries again)"; return 1
  fi
  workdir || return 1
  printf '%s\n' 'import "statusarea" as SfBarStatus' 'import QtGraphicalEffects 1.0' > "$W/imports"
  if ! insert "$C" 'import "windowwrappers"' "$W/imports" a "$W/c1" \
     || ! insert "$W/c1" '                id: indicatorApplicationForeground' "$B" a "$W/c2"; then
    echo "compositor: this home screen version is not supported"; return 1
  fi
  if [ "$(grep -cF -e "$MARK_C" "$W/c2")" != 1 ] \
     || [ "$(lines "$W/c2")" != $(($(lines "$C") + $(lines "$W/imports") + $(lines "$B"))) ]; then
    echo "compositor: patch failed"; return 1
  fi
  # on trial from here on, whatever happens next
  if ! boot > "$P" || ! keep "$C" "$D/compositor.qml.orig" || ! put "$W/c2" "$C"; then echo "compositor: patch failed"; return 1; fi
  echo "top bar over apps added"
}

patch_home() {
  has "$H" "$MARK_H" && return 0
  B=$D/home-block.qml
  needs_common "$H" home || return 1
  need "$H" '^ *id: statusBar$' home || return 1
  if gave_up "$(key "$H" "$B")"; then
    echo "home: the home screen did not start with the panel on this version: left alone ('sfbar-apply retry' tries again)"; return 1
  fi
  workdir || return 1
  printf '%s\n' 'import QtGraphicalEffects 1.0' > "$W/import"
  if ! insert "$H" 'import "../statusarea"' "$W/import" a "$W/h1" \
     || ! insert "$W/h1" '        StatusBar {' "$B" b "$W/h2"; then
    echo "home: this home screen version is not supported"; return 1
  fi
  # the panel replaces the bar's own faint shading (only if that line is unique)
  if [ "$(grep -c '^            backgroundVisible: true$' "$W/h2")" = 1 ]; then
    sed 's/^            backgroundVisible: true$/            backgroundVisible: false/' "$W/h2" > "$W/h3" || return 1
  else
    cp "$W/h2" "$W/h3" || return 1
  fi
  if [ "$(grep -cF -e "$MARK_H" "$W/h3")" != 1 ] \
     || [ "$(lines "$W/h3")" != $(($(lines "$H") + $(lines "$W/import") + $(lines "$B"))) ]; then
    echo "home: patch failed"; return 1
  fi
  if ! boot > "$P" || ! keep "$H" "$D/HomeLayer.qml.orig" || ! put "$W/h3" "$H"; then echo "home: patch failed"; return 1; fi
  echo "home screen panel added"
}

restore() {
  rc=0
  if has "$C" "$MARK_C"; then
    [ -f "$D/compositor.qml.orig" ] && put "$D/compositor.qml.orig" "$C" || rc=1
  fi
  if has "$H" "$MARK_H"; then
    [ -f "$D/HomeLayer.qml.orig" ] && put "$D/HomeLayer.qml.orig" "$H" || rc=1
  fi
  [ $rc = 0 ] && rm -f "$P"
  return $rc
}

# the state of the user's home screen service: "<ActiveState> <automatic restarts>"
home_state() {
  systemctl-user show lipstick.service -p ActiveState -p NRestarts 2>/dev/null | awk -F= '
    $1 == "ActiveState" { a = $2 } $1 == "NRestarts" { n = $2 } END { print (a == "" ? "none" : a), n + 0 }'
}

guard() {
  [ -f "$P" ] || return 0
  # patched in this boot: the running home screen may still be the one from before
  [ "$(boot)" != "$(sed -n 1p "$P")" ] || return 0
  if ! has "$C" "$MARK_C" && ! has "$H" "$MARK_H"; then rm -f "$P"; return 0; fi
  # wait for the home screen, however long the user takes to unlock the phone.
  # It reports ready to its service manager only once it draws (Type=notify),
  # and one that cannot load its files is stopped after a minute and started
  # again: two such restarts, or a service that failed for good, is a no.
  up=0
  while :; do
    # the home screen does not run while an OS update is installed: next boot
    [ -e /tmp/os-update-running ] && return 0
    set -- $(home_state)
    if [ "$1" = active ]; then
      up=$((up + 1))
      if [ $up -ge 2 ]; then rm -f "$P" "$F"; echo "the home screen started with the top bar"; return 0; fi
    else
      up=0
      if [ "$1" = failed ] || [ "$2" -ge 2 ]; then break; fi
    fi
    sleep 5
  done
  msg="sfbar: the home screen does not start with the top bar: putting the original files back"
  echo "$msg"; logger -t sfbar "$msg" 2>/dev/null
  # remember these versions, so the next package or OS update does not try them again
  [ -f "$D/compositor.qml.orig" ] && has "$C" "$MARK_C" && key "$D/compositor.qml.orig" "$D/compositor-block.qml" >> "$F"
  [ -f "$D/HomeLayer.qml.orig" ] && has "$H" "$MARK_H" && key "$D/HomeLayer.qml.orig" "$D/home-block.qml" >> "$F"
  restore || { echo "sfbar: restore failed"; return 1; }
  # its service manager starts the home screen again by itself, now with the
  # original files; only a service that failed for good needs a new start
  set -- $(home_state)
  if [ "$1" = failed ]; then
    systemctl-user reset-failed lipstick.service 2>/dev/null
    systemctl-user start --no-block lipstick.service 2>/dev/null
  fi
  # session services that need the home screen (app launch boosters, the
  # security and sign-in prompts, SIM prompts, ...) had their start cancelled
  # while it failed, and systemd does not try them again: once it is up with
  # the original files, start the ones that should run and do not
  i=0
  while [ $i -lt 60 ]; do
    set -- $(home_state)
    [ "$1" = active ] && break
    i=$((i + 1)); sleep 5
  done
  if [ "$1" = active ]; then
    # every app launch booster the session wants (the email app, browser and
    # camera have their own), plus a fixed list of prompts seen missing after
    # a home screen that failed at boot; starting everything that depends on
    # the home screen would also start App Support or the first-start wizard
    boosters=$(systemctl-user show -p Wants --value user-session.target booster-session.target 2>/dev/null |
               tr ' ' '\n' | grep -E '^booster-.*\.service$')
    for u in $boosters lipstick-security-ui.service jolla-signon-ui.service \
             simkit-agent.service voicecall-ui-prestart.service maliit-server.service; do
      [ -n "$(systemctl-user show -p FragmentPath --value "$u" 2>/dev/null)" ] || continue
      [ "$(systemctl-user is-active "$u" 2>/dev/null)" = active ] && continue
      systemctl-user start --no-block "$u" 2>/dev/null && echo "sfbar: started $u again"
    done
  fi
  return 0
}

MODE=${1:-apply}
case "$MODE" in
check)
  has "$C" "$MARK_C" && has "$H" "$MARK_H" ;;
restore)
  restore || { echo "restore failed"; exit 1; }
  echo "original home screen restored" ;;
apply|retry)
  [ "$MODE" = retry ] && FORCE=1
  rc=0
  patch_compositor || rc=1
  patch_home || rc=1
  exit $rc ;;
guard)
  guard ;;
*)
  echo "usage: sfbar-apply [check|restore|retry]"; exit 2 ;;
esac
