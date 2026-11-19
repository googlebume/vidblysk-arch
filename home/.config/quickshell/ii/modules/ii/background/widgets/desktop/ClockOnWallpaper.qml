pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common
import qs.modules.common.functions
import qs.modules.ii.background.widgets.clock
import QtQuick
import Quickshell

/** The two clocks that have no background: large digits and the cookie. Their look is set on the page "Widgets", the lock screen has the same. */
Item {
    id: root
    property bool cookie: false
    property bool sample: false // On the panel of the gallery

    WallpaperTone { id: tone; anchors.fill: parent; wanted: !root.cookie && !root.sample }
    readonly property bool onDark: tone.luminance < 0 ? Appearance.m3colors.darkmode : tone.luminance < 0.3
    readonly property color ink: sample ? Theme.label : ColorUtils.colorWithLightness(Appearance.colors.colPrimary, onDark ? 0.85 : 0.12)

    Loader {
        id: face
        anchors.centerIn: parent
        scale: Math.min(root.cookie ? 1 : 1000, root.width / Math.max(1, implicitWidth), root.height / Math.max(1, implicitHeight)) // The digits are curves and fill any size, the letters of the cookie would get rough
        sourceComponent: root.cookie ? hands : digits
    }
    Component { id: hands; CookieClock {} }
    Component {
        id: digits
        Item { // Without the empty parts of the lines
            implicitWidth: clock.implicitWidth
            implicitHeight: clock.implicitHeight - clock.blankAbove - clock.blankBelow
            DigitalClock {
                id: clock
                y: -blankAbove
                colText: root.ink
                renderType: Text.CurveRendering
                isVertical: digital.vertical || root.height > root.width * 1.6
            }
        }
    }
}
