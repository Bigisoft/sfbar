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
Requires:   qt5-qtgraphicaleffects
Requires:   jolla-settings
Requires:   python3-base
Requires:   glib2
Requires:   dconf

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
install -D -m 644 %{_sourcedir}/sfbar-guard.service %{buildroot}/usr/lib/systemd/system/sfbar-guard.service
install -d %{buildroot}/usr/lib/systemd/system/multi-user.target.wants
ln -s ../sfbar-guard.service %{buildroot}/usr/lib/systemd/system/multi-user.target.wants/sfbar-guard.service
install -D -m 644 %{_sourcedir}/compositor-block.qml %{buildroot}/usr/share/sfbar/compositor-block.qml
install -D -m 644 %{_sourcedir}/home-block.qml %{buildroot}/usr/share/sfbar/home-block.qml
install -D -m 644 %{_sourcedir}/TopBarSettings.qml %{buildroot}/usr/share/sfbar/TopBarSettings.qml
install -D -m 644 %{_sourcedir}/sfbar.json %{buildroot}/usr/share/jolla-settings/entries/sfbar.json
install -D -m 755 %{_sourcedir}/sfupdate-check %{buildroot}/usr/libexec/%{name}/sfupdate-check
install -D -m 644 %{_sourcedir}/%{name}-update.service %{buildroot}/usr/lib/systemd/user/%{name}-update.service
install -D -m 644 %{_sourcedir}/%{name}-update.timer %{buildroot}/usr/lib/systemd/user/%{name}-update.timer
install -D -m 644 %{_sourcedir}/%{name}.repo %{buildroot}/usr/share/sfupdate/repos.d/%{name}

%pre
# first package install over an older script install: its copy of the script
# goes; its saved originals in /usr/share/sfbar are reused by the restore below
if [ "$1" -eq 1 ]; then
    rm -f /usr/local/sbin/sfbar-apply
fi

%post
# daily update check: enabled for every user, started in the running session
# (it also takes away an update notice right after the update is installed)
systemctl --global enable %{name}-update.timer >/dev/null 2>&1 || :
if loginctl list-sessions 2>/dev/null | grep -q seat0; then
    systemctl-user daemon-reload >/dev/null 2>&1 || :
    systemctl-user start %{name}-update.timer >/dev/null 2>&1 || :
    systemctl-user start --no-block %{name}-update.service >/dev/null 2>&1 || :
fi
# the boot guard (sfbar-guard.service) is wanted by a link in the package
systemctl daemon-reload >/dev/null 2>&1 || :
# take out an older patch (other blocks) and apply the current one; the home
# screen picks it up at its next start, it is never restarted from here. The
# patch is on trial until then: the guard takes it out again at the next boot
# if the home screen does not start with it
/usr/sbin/sfbar-apply restore >/dev/null 2>&1 || :
/usr/sbin/sfbar-apply >/dev/null 2>&1 || :

# an OS update replaced the home screen files: patch the new ones, if the
# patch fits them and the guard has not given up on them before
%triggerin -- lipstick-jolla-home-qt5
/usr/sbin/sfbar-apply >/dev/null 2>&1 || :

%preun
if [ "$1" -eq 0 ]; then
    if loginctl list-sessions 2>/dev/null | grep -q seat0; then
        systemctl-user stop %{name}-update.timer %{name}-update.service >/dev/null 2>&1 || :
    fi
    systemctl --global disable %{name}-update.timer >/dev/null 2>&1 || :
fi
if [ "$1" -eq 0 ]; then
    /usr/sbin/sfbar-apply restore >/dev/null 2>&1 || :
fi

%postun
if [ "$1" -eq 0 ]; then
    rm -f /usr/share/sfbar/compositor.qml.orig /usr/share/sfbar/HomeLayer.qml.orig
    rm -f /usr/share/sfbar/pending /usr/share/sfbar/failed
    rmdir /usr/share/sfbar 2>/dev/null || :
fi
systemctl daemon-reload >/dev/null 2>&1 || :

%files
%dir /usr/libexec/%{name}
/usr/libexec/%{name}/sfupdate-check
/usr/lib/systemd/user/%{name}-update.service
/usr/lib/systemd/user/%{name}-update.timer
%dir /usr/share/sfupdate
%dir /usr/share/sfupdate/repos.d
/usr/share/sfupdate/repos.d/%{name}
%defattr(-,root,root,-)
/usr/sbin/sfbar-apply
/usr/lib/systemd/system/sfbar-guard.service
/usr/lib/systemd/system/multi-user.target.wants/sfbar-guard.service
%dir /usr/share/sfbar
/usr/share/sfbar/compositor-block.qml
/usr/share/sfbar/home-block.qml
/usr/share/sfbar/TopBarSettings.qml
/usr/share/jolla-settings/entries/sfbar.json
