#!/bin/sh
# sfbar-apply: adds the top bar over apps, and a fading panel behind the
# home screen's top bar, to the Sailfish home screen (lipstick-jolla-home),
# or takes them out again.
#   sfbar-apply          patch the home screen files that are not patched (keeps the originals)
#   sfbar-apply check    exit 0 if both are patched
#   sfbar-apply restore  put the originals back
# The home screen must be restarted afterwards to load the change.
set -e
L=/usr/share/lipstick-jolla-home-qt5
C=$L/compositor.qml
H=$L/layers/HomeLayer.qml
D=/usr/share/sfbar
MARK_C="// sfbar: the top bar over apps"
MARK_H="// sfbar: fading panel behind the home screen"

has() { grep -q "$2" "$1"; }

# insert block file $3 into file $1 before (b) or after (a) the line that equals $2 (exactly once)
insert() {
  [ "$(grep -cxF -e "$2" "$1")" = 1 ] || return 1
  T=$(mktemp)
  awk -v pat="$2" -v blk="$3" -v where="$4" '
    function dump() { while ((getline l < blk) > 0) print l; close(blk) }
    $0 == pat && where == "b" { dump() }
    { print }
    $0 == pat && where == "a" { dump() }
  ' "$1" > "$T"
  cat "$T" > "$1"; rm -f "$T"
}

patch_compositor() {
  has "$C" "$MARK_C" && return 0
  grep -qxF 'import "windowwrappers"' "$C" && grep -qxF '                id: indicatorApplicationForeground' "$C" \
    || { echo "compositor: this home screen version is not supported"; return 1; }
  cp "$C" "$D/compositor.qml.orig"
  T=$(mktemp); printf '%s\n' 'import "statusarea" as SfBarStatus' 'import QtGraphicalEffects 1.0' > "$T"
  insert "$C" 'import "windowwrappers"' "$T" a; rm -f "$T"
  insert "$C" '                id: indicatorApplicationForeground' "$D/compositor-block.qml" a
  has "$C" "$MARK_C" || { cp "$D/compositor.qml.orig" "$C"; echo "compositor: patch failed"; return 1; }
  echo "top bar over apps added"
}

patch_home() {
  has "$H" "$MARK_H" && return 0
  cp "$H" "$D/HomeLayer.qml.orig"
  T=$(mktemp); printf '%s\n' 'import QtGraphicalEffects 1.0' > "$T"
  if ! insert "$H" 'import "../statusarea"' "$T" a; then rm -f "$T"; echo "home: this home screen version is not supported"; return 1; fi
  rm -f "$T"
  if ! insert "$H" '        StatusBar {' "$D/home-block.qml" b; then
    echo "home: this home screen version is not supported"; return 1
  fi
  # the panel replaces the bar's own faint shading (only if that line is unique)
  if [ "$(grep -c '^            backgroundVisible: true$' "$H")" = 1 ]; then
    sed -i 's/^            backgroundVisible: true$/            backgroundVisible: false/' "$H"
  fi
  has "$H" "$MARK_H" || { cp "$D/HomeLayer.qml.orig" "$H"; echo "home: patch failed"; return 1; }
  echo "home screen panel added"
}

case "${1:-apply}" in
check)
  has "$C" "$MARK_C" && has "$H" "$MARK_H" ;;
restore)
  if has "$C" "$MARK_C" && [ -f "$D/compositor.qml.orig" ]; then cp "$D/compositor.qml.orig" "$C"; fi
  if has "$H" "$MARK_H" && [ -f "$D/HomeLayer.qml.orig" ]; then cp "$D/HomeLayer.qml.orig" "$H"; fi
  echo "original home screen restored" ;;
apply)
  rc=0
  patch_compositor || rc=1
  patch_home || rc=1
  exit $rc ;;
*)
  echo "usage: sfbar-apply [check|restore]"; exit 2 ;;
esac
