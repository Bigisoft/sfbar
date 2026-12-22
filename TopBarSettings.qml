import QtQuick 2.6
import Sailfish.Silica 1.0
import Nemo.Configuration 1.0
import Nemo.DBus 2.0

Page {
    id: page

    ConfigurationValue {
        id: mode
        key: "/desktop/sfbar/mode"
        defaultValue: "peek"
    }

    readonly property var ids: ["peek", "always", "off"]
    readonly property var names: ["Peek", "Always visible", "Off"]
    readonly property var hints: [
        "Tap the very top edge of the screen to see the clock, battery and signal for 3 seconds. Apps stay uncovered the rest of the time.",
        "The bar stays over apps in portrait. The top strip of each app sits under it.",
        "Apps use the whole screen, as normal on Sailfish OS."
    ]
    readonly property int current: Math.max(0, ids.indexOf(String(mode.value)))

    // the user's own service manager restarts the home screen
    DBusInterface {
        id: systemd
        bus: DBus.SessionBus
        service: "org.freedesktop.systemd1"
        path: "/org/freedesktop/systemd1"
        iface: "org.freedesktop.systemd1.Manager"
    }
    RemorsePopup { id: remorse }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width

            PageHeader { title: "Top bar in apps" }

            ComboBox {
                label: "Show the top bar"
                currentIndex: page.current
                menu: ContextMenu {
                    Repeater {
                        model: page.names
                        MenuItem { text: modelData; onClicked: mode.value = page.ids[index] }
                    }
                }
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryHighlightColor
                text: page.hints[page.current]
            }

            Item { width: 1; height: Theme.paddingLarge }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
                text: "The bar never shows over the home screen, the lock screen, alarms, the camera, landscape apps or full-screen games. Notifications still appear on top. Changes apply at once."
            }

            SectionHeader { text: "After installing or updating" }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
                text: "The home screen loads the top bar when it starts. After installing or updating, restart the phone, or restart just the home screen here. This closes your open apps."
            }

            Item { width: 1; height: Theme.paddingMedium }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Restart home screen"
                onClicked: remorse.execute("Restarting the home screen", function () {
                    systemd.call("RestartUnit", ["lipstick.service", "replace"])
                })
            }
        }
    }
}
