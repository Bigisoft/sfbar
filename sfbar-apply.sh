#!/bin/sh
# sfbar-apply: adds the top bar over apps to the Sailfish home screen
# (lipstick-jolla-home), or takes it out again.
#   sfbar-apply          patch compositor.qml if it is not patched (keeps the original)
#   sfbar-apply check    exit 0 if patched
#   sfbar-apply restore  put the original back
# The home screen must be restarted afterwards to load the change.
set -e
C=/usr/share/lipstick-jolla-home-qt5/compositor.qml
D=/usr/share/sfbar
MARK="// sfbar: the top bar over apps"

patched() { grep -q "$MARK" "$C"; }

case "${1:-apply}" in
check)
  patched ;;
restore)
  if patched; then
    [ -f "$D/compositor.qml.orig" ] || { echo "no saved original"; exit 1; }
    cp "$D/compositor.qml.orig" "$C"
    echo "original home screen restored"
  fi ;;
apply)
  if patched; then echo "already patched"; exit 0; fi
  # keep the pristine file of this OS version (an update replaces it)
  cp "$C" "$D/compositor.qml.orig"
  grep -q '^import "windowwrappers"$' "$C" && grep -q 'id: indicatorApplicationForeground$' "$C" \
    || { echo "this home screen version is not supported"; exit 1; }
  T=$(mktemp)
  awk -v blk="$D/compositor-block.qml" '
    { print }
    /^import "windowwrappers"$/ { print "import \"statusarea\" as SfBarStatus" }
    /id: indicatorApplicationForeground$/ { while ((getline l < blk) > 0) print l }
  ' "$C" > "$T"
  grep -q "$MARK" "$T" || { rm -f "$T"; echo "patch failed"; exit 1; }
  cat "$T" > "$C"; rm -f "$T"
  echo "home screen patched" ;;
*)
  echo "usage: sfbar-apply [check|restore]"; exit 2 ;;
esac
