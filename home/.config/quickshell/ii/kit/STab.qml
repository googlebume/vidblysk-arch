import QtQuick

/** Tab(title, systemImage:, value:) { content } for STabView */
FocusScope {
    property string title
    property string icon
    property string badge
    property var value: title
    property string section: "" // TabSection: a header in the sidebar
    property string tabRole: "" // .search: stands apart at the end
    property bool hidden: false // .hidden
    property bool lazy: true
}
