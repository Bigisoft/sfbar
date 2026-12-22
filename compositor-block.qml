                // sfbar: the top bar over apps (modes: peek, always, off; Settings > Look and feel > Top bar in apps)
                Item {
                    id: sfbar
                    width: parent.width
                    height: sfbarStatus.height
                    z: 1000
                    // portrait apps only: never over the home screen, lock screen, alarms,
                    // the camera, landscape or apps that turn off the edge gestures
                    readonly property bool allowed: appLayerItem.exposed && !root.homeVisible
                        && !lockScreenLayerItem.exposed && !alarmLayerItem.exposed && !cameraLayerItem.exposed
                        && !root.topmostWindowRequestsGesturesDisabled && root.topmostWindowAngle % 180 == 0
                    property bool peeked: false
                    readonly property bool shown: allowed && (sfbarMode.value === "always" || (sfbarMode.value === "peek" && peeked))
                    onAllowedChanged: if (!allowed) peeked = false
                    ConfigurationValue { id: sfbarMode; key: "/desktop/sfbar/mode"; defaultValue: "peek" }
                    Timer { id: sfbarHide; interval: 3000; onTriggered: sfbar.peeked = false }
                    // see-through panel like the notification banners, so the bar reads over light apps too
                    Rectangle {
                        width: parent.width
                        height: sfbarStatus.height
                        y: sfbarStatus.y
                        opacity: sfbarStatus.opacity
                        visible: sfbarStatus.visible
                        color: Theme.rgba(Theme.overlayBackgroundColor, 0.8)
                    }
                    SfBarStatus.StatusBar {
                        id: sfbarStatus
                        width: parent.width
                        backgroundVisible: true
                        updatesEnabled: sfbar.shown
                        y: sfbar.shown ? 0 : -height
                        opacity: sfbar.shown ? 1 : 0
                        visible: opacity > 0
                        Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                    }
                    // peek mode: a tap on the very top edge shows the bar for 3 seconds
                    MouseArea {
                        width: parent.width
                        height: Theme.paddingMedium
                        enabled: sfbar.allowed && sfbarMode.value === "peek"
                        onClicked: { sfbar.peeked = true; sfbarHide.restart() }
                    }
                }
