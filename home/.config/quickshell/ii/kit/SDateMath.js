.pragma library
// Calendar arithmetic shared by the date components. Dates are local; months count from 0.

function pad(n, width) { return String(n).padStart(width, "0"); }
function key(d) { return d.getFullYear() * 10000 + d.getMonth() * 100 + d.getDate(); }
function make(y, m, d, h, min) {
    const x = new Date(2000, 0, 1, h || 0, min || 0, 0, 0);
    x.setFullYear(y, m, d); // The constructor takes years below 100 for 19xx
    return x;
}
function daysIn(y, m) { return make(y, m + 1, 0).getDate(); }
function monthIndex(d) { return d.getFullYear() * 12 + d.getMonth(); }
function withDay(time, day) { return make(day.getFullYear(), day.getMonth(), day.getDate(), time.getHours(), time.getMinutes()); }
function withMinutes(d, total) { return make(d.getFullYear(), d.getMonth(), d.getDate(), Math.floor(total / 60), total % 60); }
function minutesOf(d) { return d.getHours() * 60 + d.getMinutes(); }
function addDays(d, n) { return make(d.getFullYear(), d.getMonth(), d.getDate() + n, d.getHours(), d.getMinutes()); }
function addMonths(d, n) { // 31 January + 1 month is the last day of February
    const i = monthIndex(d) + n, y = Math.floor(i / 12), m = i - y * 12;
    return make(y, m, Math.min(d.getDate(), daysIn(y, m)), d.getHours(), d.getMinutes());
}
function clamp(d, min, max) {
    if (min && d < min) return new Date(min.getTime());
    if (max && d > max) return new Date(max.getTime());
    return d;
}
function dayAllowed(d, min, max) { return !(min && key(d) < key(min)) && !(max && key(d) > key(max)); }
function monthAllowed(i, min, max) { return !(min && i < monthIndex(min)) && !(max && i > monthIndex(max)); }
function mod(a, n) { return ((a % n) + n) % n; }

/** Order of the fields and the separator, from the short format of the locale: "dd.MM.yy" */
function order(format) {
    const names = { d: "day", M: "month", y: "year" }, found = [];
    for (const c of format) if (names[c] && !found.includes(names[c])) found.push(names[c]);
    const sep = format.match(/[dMy]([^dMy'\s]+)/);
    return { fields: found.length === 3 ? found : ["day", "month", "year"], separator: sep ? sep[1] : "." };
}
function limits(kind, cycle) {
    return { day: [1, 31], month: [1, 12], year: [1, 9999], hour: cycle === 12 ? [1, 12] : [0, 23], minute: [0, 59] }[kind];
}
/** One field gets a value as the person sees it: month from 1, hour in the current cycle. null: not a valid value */
function setField(d, kind, n, cycle) {
    const y = d.getFullYear(), m = d.getMonth(), day = d.getDate(), h = d.getHours(), min = d.getMinutes(), l = limits(kind, cycle);
    if (n < l[0] || n > l[1]) return null;
    if (kind === "day") return make(y, m, Math.min(n, daysIn(y, m)), h, min);
    if (kind === "month") return make(y, n - 1, Math.min(day, daysIn(y, n - 1)), h, min);
    if (kind === "year") return make(n, m, Math.min(day, daysIn(n, m)), h, min);
    if (kind === "hour") return make(y, m, day, cycle === 12 ? n % 12 + (h >= 12 ? 12 : 0) : n, min);
    return make(y, m, day, h, n);
}
/** Up and down inside one field: goes round and does not touch the other fields */
function step(d, kind, by, interval) {
    const y = d.getFullYear(), m = d.getMonth(), h = d.getHours(), min = d.getMinutes();
    if (kind === "day") return make(y, m, mod(d.getDate() - 1 + by, daysIn(y, m)) + 1, h, min);
    if (kind === "month") return setField(d, kind, mod(m + by, 12) + 1, 24);
    if (kind === "year") return setField(d, kind, y + by, 24) || d;
    if (kind === "hour") return make(y, m, d.getDate(), mod(h + by, 24), min);
    if (kind === "period") return make(y, m, d.getDate(), (h + 12) % 24, min);
    const grid = by > 0 ? Math.floor(min / interval) : Math.ceil(min / interval);
    return make(y, m, d.getDate(), h, mod((grid + by) * interval, 60));
}
