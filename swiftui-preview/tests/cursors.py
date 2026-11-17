"""The real cursor of a window under the pointer. A QML test cannot read it. Run: ./test.sh tests/cursors.py"""
import sys, os
from PySide6.QtCore import QPoint, QPointF, QUrl, Qt, QMetaObject
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow, QQuickItem  # noqa: the types of the scene
from PySide6.QtTest import QTest
app = QGuiApplication(sys.argv); engine = QQmlApplicationEngine()
engine.load(QUrl.fromLocalFile(os.path.join(os.path.dirname(os.path.abspath(__file__)), "cursors.qml")))
win = engine.rootObjects()[0]; QTest.qWait(500)
C = Qt.CursorShape
SHAPES = {"hand": C.PointingHandCursor, "beam": C.IBeamCursor, "arrow": C.ArrowCursor, "forbidden": C.ForbiddenCursor}
good = bad = 0
def at(x, y):
    for d in (1, 0): QTest.mouseMove(win, QPoint(round(x) + d, round(y))); QTest.qWait(12)
    return win.cursor().shape()
def check(name, seen, wanted):
    global good, bad
    if seen == SHAPES[wanted]: good += 1
    else: bad += 1; print(f"FAIL!  : cursors::{name} {seen} замість {wanted}")
def later(wanted): # Qt asks again after the next frame
    for _ in range(50):
        if win.cursor().shape() == SHAPES[wanted]: break
        QTest.qWait(20)
    return win.cursor().shape()
def walk(item):
    yield item
    for child in item.childItems(): yield from walk(child)
items = [i for i in walk(win.contentItem()) if " " in i.objectName()]
for i in items:
    name, wanted, *part = i.objectName().split(); px, py = map(float, part or (0.5, 0.5))
    p = i.mapToScene(QPointF(i.width() * px, i.height() * py)); check(name, at(p.x(), p.y()), wanted)
    at(890, 750)
button = next(i for i in items if i.objectName().startswith("button ")); c = button.mapToScene(QPointF(button.width() / 2, button.height() / 2))
at(c.x(), c.y()); QMetaObject.invokeMethod(win, "toggleOff"); check("turnsOffUnderPointer", later("forbidden"), "forbidden")
QMetaObject.invokeMethod(win, "toggleOff"); check("turnsOnAgain", later("hand"), "hand")
QMetaObject.invokeMethod(win, "openMenu"); QTest.qWait(500)
seen = {at(680, y) for y in range(60, 130, 4)}; check("menuItem", C.PointingHandCursor if C.PointingHandCursor in seen else None, "hand"); check("menuItemOff", C.ForbiddenCursor if C.ForbiddenCursor in seen else None, "forbidden")
check("fieldUnderMenu", C.IBeamCursor if C.IBeamCursor in seen else C.ArrowCursor, "arrow")
QMetaObject.invokeMethod(win, "closeMenu"); QTest.qWait(400)
QMetaObject.invokeMethod(win, "openAlert"); QTest.qWait(700); f = next(i for i in items if i.objectName().startswith("field ")); p = f.mapToScene(QPointF(60, 10)); check("fieldUnderAlert", at(p.x(), p.y()), "arrow")
p = next(i for i in items if i.objectName().startswith("buttonOff ")).mapToScene(QPointF(10, 10)); check("disabledUnderAlert", at(p.x(), p.y()), "arrow")
print(f"Totals: {good} passed, {bad} failed"); sys.stdout.flush(); os._exit(bad > 0)
