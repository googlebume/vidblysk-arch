import qs.kit
import QtQuick
import QtQuick.Layouts

/** Holds the list of a dialog: an inset grouped box. */
Rectangle {
    readonly property real inset: 4 // Between the box and the highlight of a row
    Layout.fillHeight: true
    Layout.fillWidth: true
    radius: Theme.radius.card
    color: Theme.fill2
    border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }
}
