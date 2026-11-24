/** Opacity of a disabled control. Stays 1 if a disabled container is dimmed already: two times would be unreadable. */
function opacity(item, dimmed) {
    if (item.enabled) return 1;
    for (let up = item.parent; up && !up.enabled; up = up.parent)
        if (up.opacity < 1) return 1;
    return dimmed;
}
