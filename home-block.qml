        // sfbar: fading panel behind the home screen's top bar, like the one over apps
        // sfbar panel: a band behind the icon row plus a tab around the clock (the clock
        // sits lower, below the camera cutout), blurred as one layer so the shape fades
        // softly into the background, then made see-through as a whole
        Item {
            id: sfbarHomePanel
            readonly property real rowH: statusBar.height - statusBar.baseY
            readonly property real cutout: Screen.hasCutouts ? Screen.topCutout.height : 0
            readonly property real clockBottom: statusBar.baseY + (cutout + rowH) / 2 + sfbarHomePanelClock.height / 2
            width: statusBar.width
            height: clockBottom + 6 * Theme.paddingLarge
            y: statusBar.y
            visible: statusBar.visible
            opacity: statusBar.opacity * 0.6
            layer.enabled: true
            layer.effect: FastBlur { radius: 64; transparentBorder: false }
            TextMetrics {
                id: sfbarHomePanelClock
                font.pixelSize: Theme.fontSizeMedium
                font.family: Theme.fontFamilyHeading
                text: "00:00"
            }
            Rectangle {
                width: parent.width
                height: statusBar.baseY + sfbarHomePanel.rowH
                color: Theme.overlayBackgroundColor
            }
            Rectangle {
                visible: sfbarHomePanel.cutout > 0
                radius: Theme.paddingLarge
                width: sfbarHomePanelClock.width + 3 * Theme.paddingLarge
                x: (parent.width - width) / 2
                y: -radius
                height: radius + sfbarHomePanel.clockBottom + Theme.paddingSmall
                color: Theme.overlayBackgroundColor
            }
        }
