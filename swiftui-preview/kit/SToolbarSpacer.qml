import QtQuick
/** ToolbarSpacer(.fixed) splits the glass, ToolbarSpacer(.flexible) also takes the free room */
SToolbarItem { property string sizing: "fixed"; spacer: sizing; text: sizing === "flexible" ? Theme.tr("Гнучкий проміжок") : Theme.tr("Проміжок") }
