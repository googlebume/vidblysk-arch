import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/**
 * Something that can be cleaned: a checkbox, its name, what is known about it, its size. The whole row takes the click.
 */
SControl {
    id: root
    required property var item // See services/Storage.qml
    property bool chosen: false
    property bool ringShown: focusVisible // In a list the keyboard is on the list
    property real endMargin: 8
    property Component button: null // At the end
    readonly property var step: Storage.steps[item?.id] ?? null
    readonly property string blocked: item?.blocked ? Storage.say(item.blocked) : ""
    readonly property string about: [
        item?.detail ?? "",
        item?.date ? new Date(item.date * 1000).toLocaleDateString(Translation.locale, Locale.ShortFormat) : "",
        item?.note ? Storage.say(item.note) : ""
    ].filter(text => text).join(" · ")
    signal picked(bool chosen)

    implicitHeight: Math.max(row.implicitHeight + 8, Appearance.sizes.controlHeight)
    liquid: false
    enabled: blocked === "" && !Storage.busy
    opacity: 1 // Why it cannot be chosen has to be readable
    role: Accessible.CheckBox
    label: item ? `${Storage.nameOf(item)}, ${Storage.sizeOf(item)}` : ""
    Accessible.description: [about, blocked].filter(text => text).join(". ")
    Accessible.checkable: true
    Accessible.checked: chosen
    onClicked: picked(!chosen)

    SFocusRing { shown: root.ringShown; gap: -3; targetRadius: Theme.radius.small }
    RowLayout {
        id: row
        anchors { left: parent.left; right: parent.right; leftMargin: 8; rightMargin: root.endMargin; verticalCenter: parent.verticalCenter }
        spacing: 10
        SToggle { // Only the picture of one, the row does the rest
            focusable: false
            enabled: root.enabled
            isOn: root.chosen
            Accessible.ignored: true
            onToggled: {
                isOn = Qt.binding(() => root.chosen);
                root.picked(!root.chosen);
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere // The full name: it is what the choice depends on
                textFormat: Text.PlainText
                text: root.item ? Storage.nameOf(root.item) : ""
                color: Appearance.colors.colOnLayer1
            }
            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                textFormat: Text.PlainText
                font.pixelSize: Appearance.font.pixelSize.smaller
                text: root.about
                color: Appearance.colors.colSubtext
            }
            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                font.pixelSize: Appearance.font.pixelSize.smaller
                text: root.blocked
                color: Appearance.colors.colOnSecondaryContainer
            }
        }
        SSpinner {
            visible: root.step?.state === "running"
            size: 14
        }
        MaterialSymbol {
            visible: root.step?.state === "done"
            text: "check"
            iconSize: Appearance.font.pixelSize.larger
            color: Theme.success
            Accessible.name: Translation.tr("Done")
        }
        StyledText {
            text: root.item ? Storage.sizeOf(root.item) : ""
            font.features: ({ tnum: 1 })
            color: Appearance.colors.colSubtext
        }
        Loader {
            active: root.button !== null
            visible: active
            sourceComponent: root.button
        }
    }
}
