pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.services

/** The menu of a tray app as an SMenu. Submenus are read ahead, as deep as they go: an SMenu wants to know what is in them. */
MenuWindow {
    id: root
    required property QsMenuHandle trayItemMenuHandle
    property string trayItemId: ""

    property list<var> handles: [trayItemMenuHandle]
    function childrenOf(handle: var): var {
        for (let i = 0; i < openers.count; i++) {
            const opener = openers.objectAt(i);
            if (opener?.menu === handle) return opener.children.values;
        }
        return [];
    }
    function read(): void {
        const found = [trayItemMenuHandle];
        for (let i = 0; i < found.length && found.length < 40; i++) // An app may make them without an end
            for (const entry of childrenOf(found[i])) if (entry.hasChildren) found.push(entry);
        if (found.length !== handles.length || found.some((h, i) => h !== handles[i])) handles = found;
    }
    Instantiator {
        id: openers
        model: ScriptModel { values: root.handles }
        QsMenuOpener {
            required property var modelData
            readonly property var entries: children.values
            menu: modelData
            onEntriesChanged: Qt.callLater(root.read)
        }
    }

    function itemsOf(handle: var): var {
        const entries = childrenOf(handle);
        return entries.map(entry => {
            if (entry.isSeparator) return "-";
            const item = { text: entry.text, enabled: entry.enabled, image: entry.icon };
            if (entry.buttonType !== QsMenuButtonType.None) item.checked = entry.checkState === Qt.PartiallyChecked ? "mixed" : entry.checkState === Qt.Checked;
            if (entry.hasChildren) {
                item.items = itemsOf(entry);
                if (item.items.length === 0) item.items = [{ text: "…", enabled: false }];
            } else item.action = () => entry.triggered();
            return item;
        });
    }
    items: {
        openers.count;
        const own = itemsOf(trayItemMenuHandle);
        if (trayItemId === "") return own;
        return [{ text: TrayService.isPinned(trayItemId) ? Translation.tr("Unpin") : Translation.tr("Pin"), icon: "keep", action: () => TrayService.togglePin(trayItemId) }, "-", ...own];
    }
}
