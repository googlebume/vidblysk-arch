pragma Singleton
pragma ComponentBehavior: Bound
import qs.modules.common

/**
 * The widgets of the lock screen, the same on all screens. They only show, as anyone can touch a locked computer: BR-4 of the design.
 * The clock and the bar with the password tell where they are by `occupy`. To edit: DesktopEdit.startLock().
 */
WidgetBoard {
    saved: Config.options.lock.widgets
    target: "lockWidgets"
    centred: true
    readOnly: true
    press: action => {
        switch (action) {
        case "previous": MprisController.previous(); return true;
        case "toggle": MprisController.togglePlaying(); return true;
        case "next": MprisController.next(); return true;
        }
        return false;
    }
}
