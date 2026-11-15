import QtQuick

/**
 * ShareLink(item:subject:message:preview:). There is no system share sheet on Linux, so it opens a menu:
 * the preview, copying, mail, the browser, and `services` of the app: [{ text, icon, action }].
 */
SMenuButton {
    id: root
    property string item // A link or a text
    property string subject
    property string message
    property string previewTitle: subject || item
    property var services: []
    property bool opensExternally: true // false: only the signal
    signal shared(string service)
    readonly property bool isLink: /^[a-z]+:\/\//i.test(item)
    text: Theme.tr("Поділитися")
    icon: "ios_share"
    menuIndicator: "hidden"
    enabled: item !== ""
    items: [
        { text: previewTitle, subtitle: previewTitle === item ? "" : item, icon: isLink ? "link" : "notes", enabled: false }, "-",
        { text: isLink ? Theme.tr("Копіювати посилання") : Theme.tr("Копіювати"), icon: "content_copy", action: () => { clipboard.copy(item); shared("copy"); } },
        { text: Theme.tr("Пошта…"), icon: "mail", intent: "info", action: () => away("mail", `mailto:?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent((message ? message + "\n\n" : "") + item)}`) },
        { text: Theme.tr("Відкрити у браузері"), icon: "public", intent: "info", hidden: !isLink, action: () => away("browser", item) },
        { section: "", items: services.map(s => Object.assign({}, s, { action: () => { if (s.action) s.action(item); shared(s.text); } })) }
    ]
    function away(service: string, url: string): void { if (opensExternally) Qt.openUrlExternally(url); shared(service); }
    SMenuClipboard { id: clipboard }
}
