import qs.kit
import QtQuick
import QtQuick.Layouts

/** Title of a dialog, with a spinner while it looks for something. */
RowLayout {
    id: root
    property string text
    property bool working: false
    SText { Layout.fillWidth: true; text: root.text; style: "title2"; emphasized: true; wrapMode: Text.Wrap; Accessible.role: Accessible.Heading }
    Loader { active: root.working; visible: active; sourceComponent: SSpinner {} }
}
