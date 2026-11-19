pragma Singleton
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/** How bright the parts of the wallpaper are, for ink that lies right on it. The picture is read once, by another process, as long as somebody asks: see WallpaperTone. */
Singleton {
    id: root
    property int users: 0
    readonly property int columns: 64
    readonly property int rows: 40
    property var cells: [] // Relative luminance, 0…1, line by line. Empty: not known (yet)
    readonly property string picture: users > 0 ? MenuBar.picture : ""
    onPictureChanged: {
        reader.running = false;
        if (picture === "") return;
        reader.command = ["magick", `${decodeURIComponent(picture.replace(/^file:\/\//, ""))}[0]`, "-resize", `${columns}x${rows}!`, "-alpha", "off", "-colorspace", "LinearGray", "-depth", "16", "-compress", "none", "pgm:-"];
        reader.running = true;
    }
    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                const numbers = text.trim().split(/\s+/); // P2, columns, rows, the largest value, then the cells
                root.cells = numbers.length === 4 + root.columns * root.rows ? numbers.slice(4).map(n => n / numbers[3]) : [];
            }
        }
    }
    /** Of a part of the picture, all in 0…1. As contrast sees it: a mean of the logarithms. -1: not known */
    function under(x: real, y: real, width: real, height: real): real {
        if (cells.length === 0) return -1;
        const span = (from, size, count) => [Math.max(0, Math.min(count - 1, Math.floor(from * count))), Math.max(1, Math.min(count, Math.ceil((from + size) * count)))];
        const [left, right] = span(x, width, columns), [top, bottom] = span(y, height, rows);
        let sum = 0, count = 0;
        for (let row = top; row < bottom; row++) for (let column = left; column < right; column++, count++) sum += Math.log(cells[row * columns + column] + 0.05);
        return count ? Math.exp(sum / count) - 0.05 : -1;
    }
}
