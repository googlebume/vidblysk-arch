import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.kit
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.common.widgets.widgetCanvas
import qs.modules.ii.background.widgets

/** The clock of the lock screen. On the desktop there is desktop/ClockContent.qml, this one only until DesktopWidgets.adoptOldClock has moved it there. */
AbstractBackgroundWidget {
    id: root

    readonly property var options: Config.options.lock.clock
    readonly property var old: Config.options.background.widgets.clock
    configEntry: options
    placementStrategy: options.place
    usualSize: options.look === "hands" ? Qt.size(230, 230) : Qt.size(300, 120)

    implicitHeight: contentColumn.implicitHeight
    implicitWidth: contentColumn.implicitWidth

    readonly property string look: locked ? options.look : !old.enable || old.showOnlyWhenLocked ? "none" : old.style === "cookie" ? "hands" : "digital"
    readonly property bool appleLockClock: look === "large" // macOS style, at the top of the lock screen
    readonly property bool cookieLook: look === "hands"
    readonly property bool forceCenter: locked && (appleLockClock || options.place === "center" || options.place !== "free" && LockLook.kind === "color")
    property bool wallpaperSafetyTriggered: false
    needsColText: options.look !== "hands"
    x: forceCenter ? ((root.screenWidth - root.width) / 2) : targetX
    y: appleLockClock ? root.screenHeight * 0.1 : forceCenter ? ((root.screenHeight - root.height) / 2) : targetY
    // Where it is at rest, also while it is dragged
    readonly property rect area: Qt.rect(forceCenter ? (screenWidth - width) / 2 : targetX, appleLockClock ? screenHeight * 0.1 : forceCenter ? (screenHeight - height) / 2 : targetY, width, height)
    visibleWhenLocked: true
    draggable: options.look !== "large" && options.place === "free"
    preventStealing: true // In the preview of the settings the page would scroll
    Accessible.role: Accessible.StaticText
    Accessible.name: `${DateTime.time}, ${DateTime.longDate}`

    Binding {
        target: GlobalStates
        property: "lockClock"
        when: !root.locked && root.QsWindow.window?.screen === Quickshell.screens[0]
        value: ({ x: root.targetX, y: root.targetY, onDark: root.dominantColorIsDark })
        restoreMode: Binding.RestoreNone
    }

    readonly property var quote: locked ? options.quote : old.quote
    readonly property var digital: locked ? options.digital : old.digital
    property var textHorizontalAlignment: {
        if (!root.digital.adaptiveAlignment || root.forceCenter || root.digital.vertical)
            return Text.AlignHCenter;
        if (root.x < root.scaledScreenWidth / 3)
            return Text.AlignLeft;
        if (root.x > root.scaledScreenWidth * 2 / 3)
            return Text.AlignRight;
        return Text.AlignHCenter;
    }

    Column {
        id: contentColumn
        anchors.centerIn: parent
        spacing: 10

        FadeLoader {
            id: cookieClockLoader
            anchors.horizontalCenter: parent.horizontalCenter
            shown: root.cookieLook
            fade: false
            sourceComponent: Column {
                spacing: 10
                CookieClock {
                    options: root.locked ? root.options.hands : root.old.cookie
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                FadeLoader {
                    anchors.horizontalCenter: parent.horizontalCenter
                    shown: root.quote.enable && root.quote.text !== ""
                    sourceComponent: CookieQuote { text: root.quote.text }
                }
            }
        }

        FadeLoader {
            id: digitalClockLoader
            anchors.horizontalCenter: parent.horizontalCenter
            shown: root.look === "digital"
            fade: false
            sourceComponent: DigitalClock {
                digital: root.digital
                quote: root.quote
                colText: root.colText
                textHorizontalAlignment: root.textHorizontalAlignment
            }
        }
        FadeLoader {
            anchors.horizontalCenter: parent.horizontalCenter
            shown: root.appleLockClock
            fade: false
            sourceComponent: AppleLockClock {
                showDate: root.options.large.showDate
                colText: root.colText
            }
        }
        StatusRow {
            anchors.horizontalCenter: parent.horizontalCenter
        }
    }

    component StatusRow: Item {
        id: statusText
        implicitHeight: statusTextBg.implicitHeight
        implicitWidth: statusTextBg.implicitWidth
        StyledRectangularShadow {
            target: statusTextBg
            visible: statusTextBg.visible && root.cookieLook
            opacity: statusTextBg.opacity
        }
        Rectangle {
            id: statusTextBg
            anchors.centerIn: parent
            clip: true
            opacity: (safetyStatusText.shown || lockStatusText.shown) ? 1 : 0
            visible: opacity > 0
            implicitHeight: statusTextRow.implicitHeight + 5 * 2
            implicitWidth: statusTextRow.implicitWidth + 5 * 2
            radius: Theme.radius.control
            color: ColorUtils.transparentize(Appearance.colors.colSecondaryContainer, root.cookieLook ? 0 : 1)

            Behavior on implicitWidth { SSpring {} }
            Behavior on implicitHeight { SSpring {} }
            Behavior on opacity { NumberAnimation { duration: Theme.duration(200); easing.type: Easing.OutCubic } }

            RowLayout {
                id: statusTextRow
                anchors.centerIn: parent
                spacing: 14
                Item {
                    Layout.fillWidth: root.textHorizontalAlignment !== Text.AlignLeft
                    implicitWidth: 1
                }
                ClockStatusText {
                    id: safetyStatusText
                    shown: root.wallpaperSafetyTriggered
                    statusIcon: "hide_image"
                    statusText: Translation.tr("Wallpaper safety enforced")
                }
                ClockStatusText {
                    id: lockStatusText
                    shown: root.locked && root.look !== "none" && Config.options.lock.showLockedText
                    statusIcon: "lock"
                    statusText: Translation.tr("Locked")
                }
                Item {
                    Layout.fillWidth: root.textHorizontalAlignment !== Text.AlignRight
                    implicitWidth: 1
                }
            }
        }
    }

    component ClockStatusText: Row {
        id: statusTextRow
        property alias statusIcon: statusIconWidget.text
        property alias statusText: statusTextWidget.text
        property bool shown: true
        property color textColor: root.cookieLook ? Appearance.colors.colOnSecondaryContainer : root.colText
        opacity: shown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(200); easing.type: Easing.OutCubic } }
        spacing: 4
        MaterialSymbol {
            id: statusIconWidget
            anchors.verticalCenter: statusTextRow.verticalCenter
            iconSize: Appearance.font.pixelSize.huge
            color: statusTextRow.textColor
            style: Text.Raised
            styleColor: Appearance.colors.colShadow
        }
        ClockText {
            id: statusTextWidget
            animateChange: false
            color: statusTextRow.textColor
            horizontalAlignment: root.textHorizontalAlignment
            anchors.verticalCenter: statusTextRow.verticalCenter
            font {
                pixelSize: Appearance.font.pixelSize.large
                weight: Font.Normal
            }
            style: Text.Raised
            styleColor: Appearance.colors.colShadow
        }
    }
}
