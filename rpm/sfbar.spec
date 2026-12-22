# Scripts and QML only
BuildArch:  noarch
AutoReqProv: no

Name:       sfbar
Version:    %{?ver}%{!?ver:0.0.0}
Release:    1
Summary:    Top bar in apps: the clock, battery and signal inside any app
License:    MIT
URL:        https://github.com/Bigisoft/sfbar
Requires:   lipstick-jolla-home-qt5
Requires:   jolla-settings

%description
Shows the Sailfish OS top bar (clock, battery, signal) over native and
Android apps, as a tap-to-peek bar or always visible, and adds a soft
fading panel behind the home screen's top bar. Switch modes in Settings >
Look and feel > Top bar in apps. The home screen loads the change at its
next start (reboot, or the button on the Settings page). Made for Jolla
phones.

%install
rm -rf %{buildroot}
install -D -m 755 %{_sourcedir}/sfbar-apply.sh %{buildroot}/usr/sbin/sfbar-apply
install -D -m 644 %{_sourcedir}/compositor-block.qml %{buildroot}/usr/share/sfbar/compositor-block.qml
install -D -m 644 %{_sourcedir}/home-block.qml %{buildroot}/usr/share/sfbar/home-block.qml
install -D -m 644 %{_sourcedir}/TopBarSettings.qml %{buildroot}/usr/share/sfbar/TopBarSettings.qml
install -D -m 644 %{_sourcedir}/sfbar.json %{buildroot}/usr/share/jolla-settings/entries/sfbar.json

%pre
# first package install over an older script install: its copy of the script
# goes; its saved originals in /usr/share/sfbar are reused by the restore below
if [ "$1" -eq 1 ]; then
    rm -f /usr/local/sbin/sfbar-apply
fi

%post
# take out an older patch (other blocks) and apply the current one; the home
# screen picks it up at its next start, it is never restarted from here
/usr/sbin/sfbar-apply restore >/dev/null 2>&1 || :
/usr/sbin/sfbar-apply >/dev/null 2>&1 || :

# an OS update replaced the home screen files: patch the new ones
%triggerin -- lipstick-jolla-home-qt5
/usr/sbin/sfbar-apply >/dev/null 2>&1 || :

%preun
if [ "$1" -eq 0 ]; then
    /usr/sbin/sfbar-apply restore >/dev/null 2>&1 || :
fi

%postun
if [ "$1" -eq 0 ]; then
    rm -f /usr/share/sfbar/compositor.qml.orig /usr/share/sfbar/HomeLayer.qml.orig
    rmdir /usr/share/sfbar 2>/dev/null || :
fi

%files
%defattr(-,root,root,-)
/usr/sbin/sfbar-apply
%dir /usr/share/sfbar
/usr/share/sfbar/compositor-block.qml
/usr/share/sfbar/home-block.qml
/usr/share/sfbar/TopBarSettings.qml
/usr/share/jolla-settings/entries/sfbar.json
