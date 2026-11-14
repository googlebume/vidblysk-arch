.pragma library
// The picture that is carried belongs to nobody: a drop often removes the view it was taken from, and the picture still has to fly
// to its place. A component made in a library has the context of the engine, so it outlives the view.
let made = null;
function make(scene, properties) {
    if (!made) made = Qt.createComponent("SDragPreview.qml");
    return made.createObject(scene, properties);
}
