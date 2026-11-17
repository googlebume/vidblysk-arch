pragma Singleton
import QtQuick
import Quickshell
import qs.kit

/** The press of the kit for controls that are not SControl. Such a control names its visible body: `readonly property Item plate: background` */
Singleton {
    function press(item: Item, x: real, y: real): void { SLiquid.press(item, x, y); }
    function move(item: Item, x: real, y: real): void { SLiquid.move(item, x, y); }
    function release(item: Item): void { SLiquid.release(item); }
}
