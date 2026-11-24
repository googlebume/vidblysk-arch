import QtQuick
import QtQuick.Effects
import qs.modules.common
import qs.modules.common.functions

/** `target` with a soft shadow. Hide the target itself. Not DropShadow of Qt5Compat: it compiles its shader while the shell runs, and the compiler stays in memory with 12 MB. */
MultiEffect {
    required property Item target
    source: target
    anchors.fill: source
    shadowEnabled: Appearance.shadowsEnabled
    shadowColor: ColorUtils.transparentize(Appearance.colors.colShadow, 0.3)
    shadowOpacity: Appearance.shadowStrength
    blurMax: 8
    shadowBlur: 1
}
