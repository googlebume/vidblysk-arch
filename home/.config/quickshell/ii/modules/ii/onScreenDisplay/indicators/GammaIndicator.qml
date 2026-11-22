import qs.services
import qs.modules.ii.onScreenDisplay

OsdValueIndicator {
    icon: "wb_twilight"
    name: Translation.tr("Gamma")
    from: Hyprsunset.gammaLowerLimit / 100
    value: Hyprsunset.gamma / 100
    onMoved: at => Hyprsunset.setGamma(Math.round(at * 100))
}
