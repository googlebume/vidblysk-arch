pragma ComponentBehavior: Bound
import qs
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell

/** The search field with its two buttons. The keys that belong to the results are given away with `keyPressed`. */
Item {
    id: root
    property bool animateWidth: false
    property alias searchInput: field
    property string searchingText
    signal keyPressed(var event)
    signal accepted
    implicitWidth: 620
    implicitHeight: 56

    function forceFocus(): void { field.input.forceActiveFocus(); }

    enum SearchPrefixType { Action, App, Clipboard, Emojis, Math, ShellCommand, WebSearch, DefaultSearch }

    property var searchPrefixType: {
        const prefix = Config.options.search.prefix;
        if (searchingText.startsWith(prefix.action)) return SearchBar.SearchPrefixType.Action;
        if (searchingText.startsWith(prefix.app)) return SearchBar.SearchPrefixType.App;
        if (searchingText.startsWith(prefix.clipboard)) return SearchBar.SearchPrefixType.Clipboard;
        if (searchingText.startsWith(prefix.emojis)) return SearchBar.SearchPrefixType.Emojis;
        if (searchingText.startsWith(prefix.math)) return SearchBar.SearchPrefixType.Math;
        if (searchingText.startsWith(prefix.shellCommand)) return SearchBar.SearchPrefixType.ShellCommand;
        if (searchingText.startsWith(prefix.webSearch)) return SearchBar.SearchPrefixType.WebSearch;
        return SearchBar.SearchPrefixType.DefaultSearch;
    }
    readonly property string prefixIcon: ({
        [SearchBar.SearchPrefixType.Action]: "settings_suggest",
        [SearchBar.SearchPrefixType.App]: "apps",
        [SearchBar.SearchPrefixType.Clipboard]: "content_paste_search",
        [SearchBar.SearchPrefixType.Emojis]: "add_reaction",
        [SearchBar.SearchPrefixType.Math]: "calculate",
        [SearchBar.SearchPrefixType.ShellCommand]: "terminal",
        [SearchBar.SearchPrefixType.WebSearch]: "travel_explore",
    })[searchPrefixType] ?? "search"

    SIcon { x: 16; anchors.verticalCenter: parent.verticalCenter; size: 26; color: Theme.label2; name: root.prefixIcon }
    STextField {
        id: field
        readonly property int typeSize: Theme.textSize("title")
        x: 56
        width: buttons.x - x - 12
        anchors.verticalCenter: parent.verticalCenter
        focus: true
        controlSize: "extraLarge"
        textFieldStyle: "plain"
        Accessible.name: hint.text
        onTextChanged: LauncherSearch.query = text
        onSubmitted: root.accepted()
        onKeyPressed: event => root.keyPressed(event)
        Binding { target: field.input; property: "font.pixelSize"; value: field.typeSize } // The kit has no field of this size
        Connections { // The kit selects the text when the focus comes. A prefix or the first letters must stay then, only an old query goes
            target: field.input
            function onActiveFocusChanged() { Qt.callLater(field.keepText); }
        }
        function keepText(): void { if (LauncherSearch.query !== "" && input?.activeFocus) input.cursorPosition = input.length; }
        SText {
            id: hint
            visible: field.text === "" && !(field.input?.preeditText ?? "")
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            elide: Text.ElideRight
            font.pixelSize: field.typeSize
            color: Theme.placeholder
            text: Translation.tr("Search, calculate or run a command")
        }
    }
    Row {
        id: buttons
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 4
        Tool {
            icon: "image_search"
            label: Translation.tr("Google Lens")
            onTriggered: {
                GlobalStates.overviewOpen = false;
                Quickshell.execDetached(["qs", "-p", Quickshell.shellPath(""), "ipc", "call", "region", "search"]);
            }
        }
        Tool {
            icon: "music_cast"
            label: Translation.tr("Recognize music")
            toggled: SongRec.running
            buttonStyle: toggled ? "bordered" : "borderless"
            onTriggered: SongRec.toggleRunning()
        }
    }
    component Tool: SButton {
        id: tool
        width: 36
        height: 36
        controlSize: "extraLarge"
        buttonStyle: "borderless"
        borderShape: "circle"
        SHelpTag { text: tool.label }
    }
}
