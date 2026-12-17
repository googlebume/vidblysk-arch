.pragma library

// As on the box of a disk, not in powers of two. `tr` is Translation.tr, `locale` is Translation.locale
function format(bytes, tr, locale) {
    const units = [[1e12, "%1 TB", 1], [1e9, "%1 GB", 1], [1e6, "%1 MB", 0], [1e3, "%1 KB", 0]];
    for (const [size, name, digits] of units) {
        if (bytes >= size) return tr(name).arg(Number(bytes / size).toLocaleString(locale, "f", digits));
    }
    return tr("%1 B").arg(Math.max(0, Math.round(bytes)));
}
