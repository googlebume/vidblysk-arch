import QtQuick
import qs.kit

/** Edge light of the kit, as strong as chosen in Settings. Put inside a rounded rectangle. */
SGlassRim {
    opacity: Math.min(1, Theme.glassRim)
    visible: !Theme.increaseContrast && Theme.glassRim > 0
}
