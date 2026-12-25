#!/usr/bin/env bash
# The text of one version from CHANGELOG.md: lib/release-notes.sh 1.9.0
set -euo pipefail
awk -v v="$1" '/^## \[/{on = index($0, "## [" v "]") == 1; next} /^\[[0-9.]+\]: /{on = 0} on' "$(dirname "$(realpath "$0")")/../CHANGELOG.md" | sed -e '/./,$!d'
