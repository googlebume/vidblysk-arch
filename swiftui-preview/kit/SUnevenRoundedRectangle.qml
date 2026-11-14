import QtQuick
import "SShapeMath.js" as M

/** UnevenRoundedRectangle(topLeadingRadius:…) */
SShape {
    property real topLeadingRadius: 0
    property real bottomLeadingRadius: 0
    property real bottomTrailingRadius: 0
    property real topTrailingRadius: 0
    property string cornerStyle: "continuous"
    outline: (w, h, inset) => M.roundedRect(w, h, [topLeadingRadius, topTrailingRadius, bottomTrailingRadius, bottomLeadingRadius].map(r => Math.max(0, r - inset)), cornerStyle === "continuous")
}
