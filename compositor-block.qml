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
                    // sfbar panel: a band behind the icon row plus a tab around the clock (the clock
                    // sits lower, below the camera cutout), blurred as one layer so the shape fades
                    // softly into the background, then made see-through as a whole
                    Item {
                        id: sfbarPanel
                        readonly property real rowH: sfbarStatus.height - sfbarStatus.baseY
                        readonly property real cutout: Screen.hasCutouts ? Screen.topCutout.height : 0
                        readonly property real clockBottom: sfbarStatus.baseY + (cutout + rowH) / 2 + sfbarPanelClock.height / 2
                        width: sfbarStatus.width
                        height: clockBottom + 6 * Theme.paddingLarge
                        y: sfbarStatus.y
                        visible: sfbarStatus.visible
                        opacity: sfbarStatus.opacity * 0.6
                        layer.enabled: true
                        layer.effect: FastBlur { radius: 64; transparentBorder: false }
                        TextMetrics {
                            id: sfbarPanelClock
                            font.pixelSize: Theme.fontSizeMedium
                            font.family: Theme.fontFamilyHeading
                            text: "00:00"
                        }
                        Rectangle {
                            width: parent.width
                            height: sfbarStatus.baseY + sfbarPanel.rowH
                            color: Theme.overlayBackgroundColor
                        }
                        Rectangle {
                            visible: sfbarPanel.cutout > 0
                            radius: Theme.paddingLarge
                            width: sfbarPanelClock.width + 3 * Theme.paddingLarge
                            x: (parent.width - width) / 2
                            y: -radius
                            height: radius + sfbarPanel.clockBottom + Theme.paddingSmall
                            color: Theme.overlayBackgroundColor
                        }
                    }
                    SfBarStatus.StatusBar {
                        id: sfbarStatus
                        width: parent.width
                        backgroundVisible: false   // the panel above replaces the faint shading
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
