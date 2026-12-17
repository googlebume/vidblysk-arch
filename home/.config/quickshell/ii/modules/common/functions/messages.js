.pragma library

/**
 * Words for a message of a script: { text: key of a translation, args }. Always words, whatever comes in: a wrong shape is told
 * to `warn` and gives the sentence for an unknown error. `tr` is Translation.tr.
 */
function say(message, tr, warn) {
    const words = wordsOf(message, tr, 0);
    if (words !== "") return words;
    warn("A message of an unknown shape: " + shapeOf(message));
    return tr("The action failed");
}

function wordsOf(message, tr, depth) {
    if (typeof message === "string") return message.trim();
    if (typeof message === "number") return isFinite(message) ? String(message) : "";
    if (message === null || typeof message !== "object" || depth > 3) return "";
    if (typeof message.text !== "string") return wordsOf(message.text, tr, depth + 1);
    if (message.text.trim() === "") return "";
    const args = message.args === undefined || message.args === null ? [] : typeof message.args === "object" && message.args.length !== undefined ? message.args : [message.args];
    // In one go: a name may have "%2" in it
    return tr(message.text).replace(/%([1-9])/g, (_, number) => wordsOf(args[number - 1], tr, depth + 1) || "…");
}

function shapeOf(message) {
    try {
        return typeof message + " " + JSON.stringify(message);
    } catch (e) {
        return typeof message;
    }
}

/** One line for all that stopped for the same reason, there may be hundreds: [{ name, text, failed }] → [{ text, failed }] */
function together(failures) {
    const groups = new Map();
    for (const failure of failures) groups.set(failure.text, [...groups.get(failure.text) ?? [], failure]);
    return [...groups.values()].map(same => ({
        failed: same.some(failure => failure.failed),
        text: `${same.slice(0, 3).map(failure => failure.name).join(", ")}${same.length > 3 ? ` +${same.length - 3}` : ""}: ${same[0].text}`
    }));
}
