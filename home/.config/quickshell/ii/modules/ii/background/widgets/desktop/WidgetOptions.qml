pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common
import qs.modules.common.widgets
import QtQuick

/** The options of one widget, next to it. Made from WidgetKinds.optionsOf(type); each change is seen at once. */
SPopover {
    id: root
    required property WidgetFrame frame
    required property WidgetBoard board // Not of the frame: that one goes first when the widget is removed
    readonly property var options: board.optionsFor(frame?.entry ?? null)
    source: frame
    arrowEdge: "bottom" // At a side it could go up under the menu bar
    background: "solid" // It lies over the content of its own window
    label: root.board.types[frame?.type]?.name ?? ""
    onDismissed: root.board.endStep()
    Keys.onPressed: event => { // A text field with something to take back does it before this
        if (!event.matches(StandardKey.Undo)) return;
        event.accepted = true;
        root.board.undo();
    }

    Item {
        id: sheet
        width: Math.round(330 * Math.min(1.5, Theme.textScale))
        height: form.implicitHeight
        SForm {
            id: form
            width: parent.width
            formStyle: "grouped"
            SSection {
                header: root.label
                Repeater {
                    model: root.options.length
                    Line {}
                }
            }
        }
    }

    component Line: SLabeledContent {
        id: line
        required property int index
        readonly property var option: root.options[index] ?? {}
        readonly property var value: root.frame?.values[option.key]
        function set(value: var): void { if (root.frame && value !== line.value) root.board.setOptions(root.frame.modelData, { [option.key]: value }); }
        title: option.name ?? ""
        subtitle: option.note ?? ""
        Loader { sourceComponent: ({ "switch": toggle, choice, text: field, many: line.option.choices?.[0]?.icon ? chips : many, number, file })[line.option.kind] ?? null }

        Component {
            id: toggle
            SToggle {
                toggleStyle: "switch"
                text: line.title
                labelsHidden: true
                isOn: line.value === true
                onToggled: on => {
                    line.set(on);
                    isOn = Qt.binding(() => line.value === true); // The press has cut it
                }
            }
        }
        Component {
            id: choice
            SPicker {
                text: line.title
                labelsHidden: true
                opaque: true
                options: line.option.choices.map(c => ({ text: c.name, icon: c.icon ?? "", tag: c.value }))
                selection: line.value
                onPicked: tag => {
                    line.set(tag);
                    selection = Qt.binding(() => line.value);
                }
            }
        }
        Component {
            id: many
            SPicker {
                text: line.title
                labelsHidden: true
                pickerStyle: "segmented"
                controlSize: "small"
                multiple: true
                options: line.option.choices.map(c => ({ text: c.name, tag: c.value }))
                selections: line.value
                onPicked: {
                    line.set(Array.from(selections));
                    selections = Qt.binding(() => line.value);
                }
            }
        }
        Component {
            id: chips
            ChipPicker {
                width: Math.round(276 * Math.max(1, Theme.textScale))
                label: line.title
                choices: line.option.choices
                selections: line.value
                onPicked: list => line.set(list)
            }
        }
        Component {
            id: field
            STextField {
                id: input
                readonly property string saved: line.value ?? ""
                width: Math.round(150 * Theme.textScale)
                title: line.title
                text: ""
                Component.onCompleted: text = saved
                onSavedChanged: if (!pause.running && text !== saved) text = saved
                onEdited: pause.restart()
                onCommitted: tell()
                Component.onDestruction: if (pause.running) tell()
                function tell(): void {
                    pause.stop();
                    line.set(text);
                }
                Timer { id: pause; interval: 600; onTriggered: input.tell() } // The weather would ask the network about each letter
            }
        }
        Component {
            id: number
            SStepper {
                text: line.title
                labelsHidden: true
                from: line.option.from
                to: line.option.to
                step: line.option.step ?? 1
                value: line.value
                onEdited: to => {
                    line.set(to);
                    value = Qt.binding(() => line.value);
                }
            }
        }
        Component {
            id: file
            Row {
                spacing: 6
                SText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: text !== ""
                    width: Math.min(implicitWidth, Math.round(110 * Theme.textScale))
                    text: String(line.value ?? "").replace(/\/+$/, "").split("/").pop()
                    elide: Text.ElideMiddle
                    level: "secondary"
                }
                SButton { icon: "image"; label: Translation.tr("Choose a file…"); controlSize: "small"; onTriggered: DesktopEdit.choose(line.value ?? "", false, path => line.set(path)) }
                SButton { icon: "folder"; label: Translation.tr("Choose a folder…"); controlSize: "small"; onTriggered: DesktopEdit.choose(line.value ?? "", true, path => line.set(path)) }
            }
        }
    }
}
