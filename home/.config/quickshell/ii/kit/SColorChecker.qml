import QtQuick

/** Checkerboard under a transparent color. Its two grays are content, the same in both themes. */
Canvas {
    property real radius: 0
    property real square: 5
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onRadiusChanged: requestPaint()
    onPaint: {
        const c = getContext("2d");
        c.reset();
        if (width <= 0 || height <= 0) return;
        c.beginPath();
        c.roundedRect(0, 0, width, height, radius, radius);
        c.clip();
        c.fillStyle = "#ffffff";
        c.fillRect(0, 0, width, height);
        c.fillStyle = "#c4c4c8";
        for (let y = 0; y * square < height; y++) for (let x = y % 2; x * square < width; x += 2) c.fillRect(x * square, y * square, square, square);
    }
}
