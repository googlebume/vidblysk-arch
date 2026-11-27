# To be sourced. ui_text KEY [ARG…]: the text of a notification in the language of the interface, with ARG in place of %1, %2.
# The keys are in translations/*.json, with /*keep*/ after the value because the tools do not look into scripts
ui_text() {
    local config="${XDG_CONFIG_HOME:-$HOME/.config}/illogical-impulse/config.json" lang file text arg i=1
    lang=$(jq -r '.language.ui // "auto"' "$config" 2>/dev/null)
    [[ -z $lang || $lang == auto ]] && lang=${LC_ALL:-${LC_MESSAGES:-$LANG}} && lang=${lang%%.*}
    file="$(dirname "${BASH_SOURCE[0]}")/../translations/$lang.json"
    text=$(jq -r --arg key "$1" '.[$key] // $key' "$file" 2>/dev/null) || text=$1
    text=${text%'/*keep*/'}
    for arg in "${@:2}"; do text=${text//"%$i"/"$arg"}; ((i++)); done
    printf '%s' "${text:-$1}"
}
