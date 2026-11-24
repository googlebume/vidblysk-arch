import QtQuick
import qs.kit

/** SButton under the names of the former button. Only SelectionDialog and ScreenshotsConfig still use it */
SButton {
    property bool primary: false // The likely choice
    text: buttonText
    property string buttonText
    buttonStyle: primary ? "borderedProminent" : "bordered"
}
