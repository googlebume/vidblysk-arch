#!/usr/bin/env bash
# Усі перевірки, по три файли одночасно: ./test-all.sh [скільки одночасно]
cd "$(dirname "$(realpath "$0")")"
printf '%s\n' tests/tst_*.qml tests/*.py | xargs -P "${1:-3}" -I{} bash -c 'r=$(./test.sh {} 2>&1 | grep -E "^Totals|^FAIL|Error|not available"); echo "{} ${r:-НЕМАЄ РЕЗУЛЬТАТУ}"'
