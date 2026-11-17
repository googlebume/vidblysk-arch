#!/usr/bin/env bash
# Перевірки натискань і клавіатури без вікна на екрані: ./test.sh [tests/tst_buttons.qml]
cd "$(dirname "$(realpath "$0")")"
mkdir -p /tmp/swiftui-preview/{text,nav,charts,date} # Знімки з тестів
case "${1:-}" in *.py) exec ./hidden.sh timeout 120 python3 "$1" ;; esac # Справжній курсор вікна QML-тест прочитати не може
./hidden.sh timeout 300 /usr/lib/qt6/bin/qmltestrunner -input "${1:-tests}"
