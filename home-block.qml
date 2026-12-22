        // sfbar: fading panel behind the home screen's top bar, like the one over apps
        Rectangle {
            width: statusBar.width
            height: statusBar.height + 2 * Theme.paddingLarge
            y: statusBar.y
            opacity: statusBar.opacity
            visible: statusBar.visible
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.rgba(Theme.overlayBackgroundColor, 0.55) }
                GradientStop { position: 0.6; color: Theme.rgba(Theme.overlayBackgroundColor, 0.45) }
                GradientStop { position: 1.0; color: Theme.rgba(Theme.overlayBackgroundColor, 0.0) }
            }
        }
