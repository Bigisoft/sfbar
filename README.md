# Top bar in apps - see the clock and battery inside any app on Sailfish OS

**Made for Jolla phones running Sailfish OS.** Tested on the Jolla Phone (2026) with Sailfish OS 5.2 (home screen lipstick-jolla-home-qt5 1.27.18).

## What it does for you

On Sailfish OS the top bar with the clock, battery and signal is part of the home screen, so it disappears as soon as you open an app, native or Android. This brings it back inside apps, in the way you choose:

- **Peek** (default): tap the very top edge of the screen and the bar slides down for 3 seconds, then fades away. Apps keep the whole screen the rest of the time.
- **Always visible**: the bar stays over apps in portrait, on a soft dark background. The top strip of each app sits under it.
- **Off**: apps use the whole screen, as normal.

Switch any time in **Settings > Look and feel > Top bar in apps**; the change applies at once.

The bar never shows over the home screen or lock screen (they have their own), alarms, the camera, landscape apps or full-screen games, and notifications still slide in on top of it.

## Screenshot

<img src="docs/always-visible.jpg" width="260" alt="The top bar in Always visible mode over the Equalizer app">

## Install

You need a Jolla phone with Sailfish OS 5.x and **Developer mode** turned on (Settings > Developer tools) with a root password set. Then, in the Terminal app:

```sh
cd ~/Downloads
curl -LO https://github.com/Bigisoft/sfbar/releases/latest/download/sfbar-aarch64.tar.gz
tar xzf sfbar-aarch64.tar.gz && chmod 700 sfbar
devel-su sh sfbar/install.sh "$PWD/sfbar"
```

`devel-su` asks for your root password. **The home screen restarts at the end, which closes your open apps.**

**After an OS update** the home screen files are replaced and the bar is gone. Run `devel-su sfbar-apply` and restart the home screen (or the phone) to bring it back.

## How it works (technical)

- `sfbar-apply` patches `/usr/share/lipstick-jolla-home-qt5/compositor.qml`, the QML scene of the Wayland compositor (lipstick). It adds `import "statusarea" as SfBarStatus` and, inside the `indicatorApplicationForeground` item (above the application layer, rotating with the top window), the block in `compositor-block.qml`: the home screen's own `StatusBar`, shown when:
  - the application layer is exposed and the home screen is not visible,
  - the lock screen, alarm and camera layers are not exposed,
  - the top window has not disabled the edge gestures (`topmostWindowRequestsGesturesDisabled`), and
  - the top window is in portrait (`topmostWindowAngle % 180 == 0`).
- The mode is the dconf key `/desktop/sfbar/mode` (`peek`, `always`, `off`), read live through `Nemo.Configuration`. In peek mode a `MouseArea` the height of `Theme.paddingMedium` along the top edge shows the bar for 3 seconds.
- Notification banners are drawn in lipstick's separate `notificationLayer` above everything, so they still cover the bar.
- The patch keeps the original file as `/usr/share/sfbar/compositor.qml.orig`. `sfbar-apply check` tells whether the patch is in place, `sfbar-apply restore` puts the original back. The patch refuses to apply if the anchor lines it needs are missing, so a changed home screen version is left alone instead of being broken.
- The Settings page is a `jolla-settings` entry (`sfbar.json`) loading `TopBarSettings.qml`.
- Apps are not resized: Sailfish apps and the App Support (Android) window take the whole screen, which is why Always visible overlaps their top strip. That is the reason for the peek mode.

## Uninstall

As root (`devel-su`):

```sh
sfbar-apply restore
rm -r /usr/share/sfbar /usr/local/sbin/sfbar-apply /usr/share/jolla-settings/entries/sfbar.json
dconf reset /desktop/sfbar/mode   # as the normal user, without devel-su
```

Then restart the phone.

## License

MIT, see [LICENSE](LICENSE). Not affiliated with Jolla.
