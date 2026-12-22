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

1. On your Jolla phone, allow apps from outside the Jolla Store: **Settings > Security > Untrusted software** and turn it on.
2. Download the latest **sfbar-...noarch.rpm** from the [Releases page](https://github.com/Bigisoft/sfbar/releases/latest) on the phone.
3. Tap the downloaded file and confirm **Install**.
4. The home screen loads the top bar when it starts: restart the phone, or go to **Settings > Look and feel > Top bar in apps** and tap **Restart home screen** (this closes your open apps).

**Updating:** download the newer RPM and tap it, then restart the home screen the same way.

**OS updates** replace the home screen files; the package notices and patches the new ones by itself. Restart the phone once after the OS update (it asks you to anyway).
## How it works (technical)

- The package (`rpm/sfbar.spec`, built by GitHub Actions in `.github/workflows/rpm.yml`) installs `/usr/sbin/sfbar-apply`, the QML blocks in `/usr/share/sfbar`, the Settings page and its `jolla-settings` entry. `%post` applies the patch, `%triggerin -- lipstick-jolla-home-qt5` re-applies it whenever an update replaces the home screen package, and `%preun` restores the originals on removal. The scriptlets never restart the home screen.
- `sfbar-apply` patches `/usr/share/lipstick-jolla-home-qt5/compositor.qml`, the QML scene of the Wayland compositor (lipstick). It adds `import "statusarea" as SfBarStatus` and, inside the `indicatorApplicationForeground` item (above the application layer, rotating with the top window), the block in `compositor-block.qml`: the home screen's own `StatusBar`, shown when:
  - the application layer is exposed and the home screen is not visible,
  - the lock screen, alarm and camera layers are not exposed,
  - the top window has not disabled the edge gestures (`topmostWindowRequestsGesturesDisabled`), and
  - the top window is in portrait (`topmostWindowAngle % 180 == 0`).
- The mode is the dconf key `/desktop/sfbar/mode` (`peek`, `always`, `off`), read live through `Nemo.Configuration`. In peek mode a `MouseArea` the height of `Theme.paddingMedium` along the top edge shows the bar for 3 seconds.
- It also patches `layers/HomeLayer.qml` (block in `home-block.qml`): a panel behind the home screen's own top bar. Both panels are a band behind the icon row plus a tab around the clock (which sits lower, below the camera cutout), drawn as one layer and blurred with `FastBlur` so they fade softly, then made see-through as a whole. The originals are kept as `.orig` files in `/usr/share/sfbar`.
- Notification banners are drawn in lipstick's separate `notificationLayer` above everything, so they still cover the bar.
- The patch keeps the original file as `/usr/share/sfbar/compositor.qml.orig`. `sfbar-apply check` tells whether the patch is in place, `sfbar-apply restore` puts the original back. The patch refuses to apply if the anchor lines it needs are missing, so a changed home screen version is left alone instead of being broken. Each patched file is written beside the real one and renamed over it when complete. A new patch is on trial until the home screen has started with it once: at the next boot `sfbar-guard.service` (root) waits for the home screen, and if it does not come up it puts the originals back and remembers that version, so it is not patched again until a newer package brings other blocks (`sfbar-apply retry` tries anyway).
- The Settings page is a `jolla-settings` entry (`sfbar.json`) loading `TopBarSettings.qml`.
- Apps are not resized: Sailfish apps and the App Support (Android) window take the whole screen, which is why Always visible overlaps their top strip. That is the reason for the peek mode.

## Update notices

Once a day the phone asks GitHub whether a newer version of this add-on is out. If there is one, you get a notification; tap it to open the download page, then install the new RPM as before. Nothing is downloaded or installed on its own, and the notice goes away once the update is installed. Turn it off in a terminal on the phone with `dconf write /apps/sfupdate/enabled false` (this turns it off for all add-ons from the same author; `dconf reset /apps/sfupdate/enabled` turns it back on).

Technical: the user timer `sfbar-update.timer` (enabled for all users with `systemctl --global enable`, runs 10 minutes after the session starts and then hourly) runs `/usr/libexec/sfbar/sfupdate-check`. Each add-on registers itself in `/usr/share/sfupdate/repos.d/sfbar` and ships its own copy of the script; the first run of a day checks every registered add-on in one go (`https://api.github.com/repos/<repo>/releases/latest`, no account or token, so only public repositories), the others find it done (state and lock in `~/.cache/sfupdate`). A newer version is kept in dconf `/apps/sfupdate/available/<package>` for the apps and announced once per version with a notification whose tap action opens the release page in the browser. On every run, and right after an install, notices for versions now installed are withdrawn.

## Something went wrong?

Commands below go in the **Terminal** app (turn on **Settings > Developer tools** first); `devel-su` asks for the developer password you set there. Removing the add-on (see Uninstall) always puts the phone back the way it was.

- **Black screen after an update or a restart**: wait. If the home screen cannot start with the top bar, Sailfish tries twice and the top bar then puts the original home screen back by itself, usually within a minute. The top bar is simply missing until a newer version fits your system again.
- **The home screen came back but some apps do not open** (Email, Camera, ...): restart the phone once. The top bar starts the usual helpers again after putting the original home screen back, but a restart is the sure way.
- **The home screen still does not come back** (or you want the top bar gone right now): connect from a computer with SSH (Developer tools) or use the Terminal, run `devel-su sfbar-apply restore`, then restart the phone.
- **The top bar was given up after an update and you want to try again**: `devel-su sfbar-apply retry`, then restart the phone.

## Uninstall

In the Terminal: `devel-su pkcon remove sfbar`. The original home screen files are put back; restart the phone to load them.
## License

MIT, see [LICENSE](LICENSE). Not affiliated with Jolla.
