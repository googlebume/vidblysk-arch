import qs.modules.ii.overlay

StyledOverlayWidget {
    id: root
    showCenterButton: true

    contentItem: NotesContent {
        radius: root.contentRadius
        isClickthrough: root.clickthrough
    }
}
