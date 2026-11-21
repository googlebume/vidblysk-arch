import qs.kit
import qs.services
import QtQuick
import QtQuick.Layouts

/** The last row of a dialog: a way to the details on the left, Done on the right. */
RowLayout {
    id: root
    property string text // Empty: only Done
    signal details
    signal done
    Layout.fillWidth: true
    SButton { visible: root.text !== ""; text: root.text; borderShape: "capsule"; onTriggered: root.details() }
    Item { Layout.fillWidth: true }
    SButton { text: Translation.tr("Done"); buttonStyle: "borderedProminent"; borderShape: "capsule"; onTriggered: root.done() }
}
