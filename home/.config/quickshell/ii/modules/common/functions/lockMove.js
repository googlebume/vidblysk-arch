.pragma library

/**
 * The settings of the lock screen used to be in three places and shared with the clocks of the desktop. What they become in `lock`,
 * so that the lock screen looks as before. `clock` is background.widgets.clock. The old values stay: the desktop still uses some of them.
 */
function moved(clock, lock) {
    const pick = (from, keys) => keys.reduce((all, key) => { all[key] = from[key]; return all; }, {});
    const font = clock.digital.font;
    return {
        clock: {
            look: !clock.enable ? "none" : lock.centerClock ? "large" : clock.styleLocked === "digital" ? "digital" : "hands",
            place: ["free", "leastBusy", "mostBusy"].includes(clock.placementStrategy) ? clock.placementStrategy : "leastBusy",
            x: clock.x,
            y: clock.y,
            digital: Object.assign(pick(clock.digital, ["adaptiveAlignment", "showDate", "animateChange", "vertical"]),
                { font: pick(font, ["family", "weight", "width", "size", "roundness"]) }),
            hands: pick(clock.cookie, ["sides", "dialNumberStyle", "hourHandStyle", "minuteHandStyle", "secondHandStyle", "dateStyle", "timeIndicators", "hourMarks",
                "constantlyRotate", "useSineCookie"]),
            quote: pick(clock.quote, ["enable", "text"])
        },
        background: { dim: lock.blur.enable ? 50 : 0 }, // It was in the code and went only with the blur
        moved: true
    };
}

/** Writes the values into the objects of the settings, one by one: they cannot be replaced whole. */
function put(values, target) {
    for (const [key, value] of Object.entries(values)) {
        if (value !== null && typeof value === "object") put(value, target[key]);
        else if (value !== undefined) target[key] = value;
    }
}
