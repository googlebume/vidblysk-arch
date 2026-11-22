import qs.services
import qs.modules.ii.onScreenDisplay

OsdValueIndicator {
    value: Audio.sink?.audio.volume ?? 0
    off: Audio.sink?.audio.muted ?? false
    icon: off || value <= 0.001 ? "volume_off" : value < 0.5 ? "volume_down" : "volume_up"
    name: Translation.tr("Volume")
    onMoved: at => Audio.setLevel(Audio.sink, at)
}
