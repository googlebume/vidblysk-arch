import qs.kit
import qs.modules.common
import QtQuick

SourceChip {
    property string query
    text: query
    address: Config.options.search.engineBaseUrl + query + (Config.options.search.excludedSites ?? []).map(site => ` -site:${site}`).join("")
    SIcon { anchors.centerIn: parent; name: "search"; size: 16 }
}
