.pragma library
// Shared logic of the text fields: reading and writing numbers, keys of macOS, the way to the form around a field

/** Number from what a person typed, or NaN. Takes both "1 234,5" and "1,234.5": the locale decides only what is unclear. */
function parseNumber(text, locale) {
    let s = text.replace(/[\s\u00a0\u202f'’]/g, "").replace(/[−–]/g, "-").replace(/(грн\.?|UAH|USD|EUR|[₴$€£%])/gi, "");
    if (!/^[+-]?[\d.,]*\d[\d.,]*$/.test(s)) return NaN;
    const group = locale.groupSeparator;
    if ((group === "," || group === ".") && new RegExp(`^[+-]?\\d{1,3}(\\${group}\\d{3})+([.,]\\d*)?$`).test(s)) s = s.split(group).join("");
    const marks = s.replace(/[^.,]/g, "");
    if (marks.length > 1) {
        const last = marks[marks.length - 1];
        const other = last === "," ? "." : ",";
        if (marks.split(last).length > 2) { // 1.234.567: only groups
            if (marks.indexOf(other) >= 0 || !/^[+-]?\d{1,3}([.,]\d{3})+$/.test(s)) return NaN;
            s = s.split(last).join("");
        } else s = s.split(other).join("");
    }
    return Number(s.replace(",", "."));
}
function formatNumber(value, format, decimals, locale, symbol) {
    if (value === null || value === undefined || isNaN(value)) return "";
    if (format === "integer") return Number(value).toLocaleString(locale, "f", 0);
    if (format === "currency") return Number(value).toLocaleCurrencyString(locale, symbol);
    const n = format === "percent" ? value * 100 : value;
    const digits = (String(Number(Number(n).toFixed(decimals))).split(".")[1] ?? "").length; // No empty zeros
    return Number(n).toLocaleString(locale, "f", digits) + (format === "percent" ? "\u00a0%" : "");
}

const inWord = c => !/[\s.,;:!?()"«»\-\/\\]/.test(c);
function wordLeft(t, p) { while (p > 0 && !inWord(t[p - 1])) p--; while (p > 0 && inWord(t[p - 1])) p--; return p; }
function wordRight(t, p) { while (p < t.length && !inWord(t[p])) p++; while (p < t.length && inWord(t[p])) p++; return p; }
function moveCursor(input, to, extend) {
    if (!extend) { input.cursorPosition = to; return; }
    const from = input.selectionStart === input.selectionEnd ? input.cursorPosition : input.cursorPosition === input.selectionStart ? input.selectionEnd : input.selectionStart;
    input.select(from, to);
}
/** Option and Command combinations. The usual ones of Linux (Ctrl) are already in Qt. Returns true when the key was used. */
function handleKey(event, input, secret) {
    const alt = event.modifiers & Qt.AltModifier, meta = event.modifiers & Qt.MetaModifier, shift = !!(event.modifiers & Qt.ShiftModifier);
    if (!alt && !meta) return false;
    const t = secret ? "" : input.text, p = input.cursorPosition, end = input.length;
    const left = meta || secret ? lineStart(input, p, secret) : wordLeft(t, p), right = meta || secret ? lineEnd(input, p, end, secret) : wordRight(t, p);
    if (event.key === Qt.Key_Left) moveCursor(input, left, shift);
    else if (event.key === Qt.Key_Right) moveCursor(input, right, shift);
    else if (event.key === Qt.Key_Backspace && !input.readOnly) input.selectedText ? input.remove(input.selectionStart, input.selectionEnd) : input.remove(left, p);
    else if (event.key === Qt.Key_Delete && !input.readOnly) input.remove(p, right);
    else if (meta && event.key === Qt.Key_Up) moveCursor(input, 0, shift);
    else if (meta && event.key === Qt.Key_Down) moveCursor(input, end, shift);
    else return false;
    event.accepted = true;
    return true;
}
function lineStart(input, p, secret) { return secret ? 0 : input.text.lastIndexOf("\n", p - 1) + 1 && p > 0 ? input.text.lastIndexOf("\n", p - 1) + 1 : 0; }
function lineEnd(input, p, end, secret) { const i = secret ? -1 : input.text.indexOf("\n", p); return i < 0 ? end : i; }

/** The nearest parent with the given mark: `isForm`, `isSection` */
function ancestor(item, mark) {
    for (let p = item.parent; p; p = p.parent) if (p[mark] === true) return p;
    return null;
}
/** Case and accents do not matter when a person looks for something */
function fold(s) { return String(s).toLocaleLowerCase().normalize("NFD").replace(/[\u0300-\u0305\u0307\u0309-\u036f]/g, ""); }
function escapeHtml(s) { return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;"); }
/** Sorts items as they are written in the page: they complete in another order */
function treeOrder(a, b) {
    const place = p => { const all = p.parent.children; for (let i = 0; i < all.length; i++) if (all[i] === p) return i; return -1; };
    const path = item => { const way = []; for (let p = item; p.parent; p = p.parent) way.unshift(place(p)); return way; };
    const x = path(a), y = path(b);
    for (let i = 0; i < Math.min(x.length, y.length); i++) if (x[i] !== y[i]) return x[i] - y[i];
    return 0;
}
