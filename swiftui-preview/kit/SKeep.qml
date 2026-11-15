import QtQml

/**
 * Writes a `var` property of a control for the user and leaves the binding of the page alive. For typed properties: Theme.write().
 * An assignment in JavaScript would throw the binding away, and a later change of the model would no longer be seen.
 *
 *   SKeep { id: kept; of: root; name: "selection"; root.selection: kept.next }
 *   kept.take(value, () => picked(value))
 *
 * The page writes the value into its model in the handler, then its binding is back at once. When the model did not change, the value
 * of the user stays, as after an assignment.
 */
Binding {
    id: root
    required property QtObject of
    required property string name // The same property as in `root.selection: kept.next`. With `target`, `property` and `value` Qt 6.12 loses the binding when the value is an array
    property var next
    property var before
    when: false
    restoreMode: Binding.RestoreBinding
    function same(a: var, b: var): bool {
        if (a === b) return true;
        if (typeof a !== "object" || typeof b !== "object" || a === null || b === null) return false;
        if (a instanceof Date) return b instanceof Date && a.getTime() === b.getTime();
        return a.length !== undefined && a.length === b.length && Array.from(a).every((v, i) => same(v, b[i]));
    }
    function put(v: var): void { // Until release()
        if (when && !same(of[name], next)) when = false; // The page has assigned something itself meanwhile
        if (!when) before = of[name];
        next = v;
        when = true;
    }
    function release(): void {
        if (!when) return;
        when = false;
        const model = of[name];
        if (!same(model, next) && same(model, before)) when = true;
        else before = undefined; // `next` stays: without a binding of the page the property goes on reading it
    }
    function take(v: var, tell: var): void { put(v); if (tell) tell(); release(); }
}
