import QtQuick

/**
 * Picker(selection:) { options } label: { text }
 * options: strings or { text, icon, tag, color, enabled, intent }. The tag is the value of `selection`, without it the text.
 * `intent` colors the press of an option in segmented and palette, only where choosing it does something: Theme.intentColor.
 * pickerStyle: automatic/menu, segmented, radioGroup, inline, palette, wheel.
 * `design: "glass"` with a `backdrop` is for segmented with one selection: the drop leaves a segment and melts into the next.
 * `multiple` with `selections` (a list of tags) is for segmented, inline and palette. `picked(tag)`: chosen by the user.
 */
Item {
    id: root
    property var options: []
    property var selection: undefined
    property bool multiple: false
    property var selections: []
    property string pickerStyle: "automatic"
    property string text
    property bool labelsHidden: false
    property string controlSize: "regular"
    property color tint: Theme.accent
    property bool horizontal: false // .horizontalRadioGroupLayout()
    property real itemHeight: 0 // .defaultWheelPickerItemHeight(…), 0: by the size of type
    property string paletteEffect: "automatic" // .paletteSelectionEffect: automatic, symbolVariant, custom (no mark of its own)
    property string design: "plain" // or "glass", for a picker over a picture
    property Item backdrop: null // What the glass bends. Must not contain the picker
    property bool opaque: false // Of the menu of pickerStyle "menu", see SMenu
    property Item hull: null // The surface a palette lies on, SGlass or SHull: it stretches with a pulled symbol
    property bool focusOnPress: true // false: a click leaves the focus where it is, see SControl
    signal picked(var tag)

    readonly property var m: Theme.metrics(controlSize)
    readonly property var items: Array.from(options ?? []).map(o => typeof o === "object" ? { text: o.text ?? "", icon: o.icon ?? "", color: o.color ?? null, intent: o.intent ?? "",
        tag: o.tag ?? o.text ?? o.icon, enabled: o.enabled ?? true } : { text: String(o), icon: "", color: null, intent: "", tag: o, enabled: true })
    readonly property int currentIndex: multiple ? -1 : items.findIndex(o => o.tag === selection)
    readonly property alias view: loader.item
    readonly property bool above: pickerStyle === "radioGroup" && !horizontal || pickerStyle === "inline" || pickerStyle === "wheel" // Label over the options
    readonly property bool titled: text !== "" && !labelsHidden
    readonly property string styleFile: ({ segmented: "SPickerSegmented", radioGroup: "SPickerRadio", inline: "SPickerInline", palette: "SPickerPalette", wheel: "SPickerWheel" })[pickerStyle] ?? "SPickerMenu"

    function has(index: int): bool {
        const o = items[index];
        return o !== undefined && (multiple ? Array.from(selections).includes(o.tag) : o.tag === selection);
    }
    function pick(index: int): void {
        const o = items[index];
        if (!o || !o.enabled || !enabled) return;
        if (multiple) {
            const list = Array.from(selections);
            return keptMany.take(list.includes(o.tag) ? list.filter(t => t !== o.tag) : items.map(i => i.tag).filter(t => t === o.tag || list.includes(t)), () => picked(o.tag));
        }
        if (o.tag !== selection) kept.take(o.tag, () => picked(o.tag));
    }
    function next(index: int, direction: int): int { // The nearest enabled one, or the same
        for (let i = index + direction; i >= 0 && i < items.length; i += direction) if (items[i].enabled) return i;
        return index < 0 ? -1 : index;
    }
    SKeep { id: kept; of: root; name: "selection"; root.selection: kept.next }
    SKeep { id: keptMany; of: root; name: "selections"; root.selections: keptMany.next }
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    implicitWidth: above ? Math.max(loader.implicitWidth, titled ? title.implicitWidth : 0) : loader.implicitWidth + (titled ? title.implicitWidth + 10 : 0)
    implicitHeight: above ? loader.implicitHeight + (titled ? title.implicitHeight + 7 : 0) : Math.max(loader.implicitHeight, titled ? title.implicitHeight : 0)

    SText { id: title; visible: root.titled; text: root.text; font.pixelSize: root.m.font; y: root.above ? 0 : (root.height - height) / 2 }
    Loader {
        id: loader
        x: root.above || !root.titled ? 0 : title.width + 10
        y: root.above && root.titled ? title.height + 7 : 0
        width: root.width - x
        height: root.height - y
        Component.onCompleted: { root.ready = true; root.load(); }
    }
    function load(): void { loader.setSource(styleFile + ".qml", { picker: root }); }
    property bool ready: false
    onStyleFileChanged: if (ready) load()
}
