import QtQuick
import Qt5Compat.GraphicalEffects
import qs.modules.common
import qs.modules.common.functions

DropShadow {
    required property var target
    source: target
    anchors.fill: source
    radius: 8
    samples: radius * 2 + 1
    color: !Appearance.shadowsEnabled ? "transparent" : Appearance.apple ? ColorUtils.transparentize(Appearance.colors.colShadow, 0.3) : Appearance.colors.colShadow
    opacity: Appearance.shadowsEnabled ? Appearance.shadowStrength : 0 // Skips the rendering, not only the look
    transparentBorder: true
}
