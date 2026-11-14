import QtQuick
import "SAnimMath.js" as Anim

/**
 * @GestureState: holds `updating` while `gesture` is active and goes back to `initial` by itself, also after a cancel.
 *   SGestureState { gesture: drag; updating: drag.translation.x; resetVelocity: drag.velocity.x }
 */
SSpringValue {
    id: root
    property var gesture: null
    property real initial: 0
    property real updating: 0
    property real resetVelocity: 0
    property real lastVelocity: 0
    readonly property bool held: gesture?.active ?? false
    preset: "snappy"
    onUpdatingChanged: if (held) { track(updating); lastVelocity = resetVelocity; }
    onHeldChanged: { if (held) track(updating); else { animateTo(initial, resetVelocity); } }
    Component.onCompleted: jump(initial)
}
