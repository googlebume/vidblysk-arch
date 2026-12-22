#!/usr/bin/env bash
# Зупиняє, якщо до репозиторію потрапило щось схоже на пароль, токен або ключ.
cd "$(dirname "$(realpath "$0")")/.."
re='gh[pousr]_[A-Za-z0-9]{20}|github_pat_[A-Za-z0-9_]{20}|sk-[A-Za-z0-9_-]{20}|AIza[0-9A-Za-z_-]{30}|xox[abpr]-|AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY|autologin\.blob|eyJ[A-Za-z0-9_-]{20,}\.|(api[_-]?key|token|secret|password)["'"'"']? *[:=] *["'"'"'][A-Za-z0-9_/+.-]{16,}["'"'"']'
if grep -rnIiE --exclude-dir=.git --exclude=check-secrets.sh "$re" . | cut -c1-60; [ "${PIPESTATUS[0]}" -eq 0 ]; then
    echo "Схоже на секрет. Приберіть це перед commit." >&2; exit 1
fi
bad=$(find . -path ./.git -prune -o \( -name '*.jks' -o -name '*.pem' -o -name 'id_rsa*' -o -name 'id_ed25519*' -o -name 'id_ecdsa*' -o -name '.netrc' -o -name '*.ovpn' -o -name '*history*' -name '.*' -o -name '*.kdbx' \) -print)
if [ -n "$bad" ]; then echo "Приватні файли: $bad" >&2; exit 1; fi
# Особисте: шлях до домашньої папки й пошта Git (зокрема всередині двійкових файлів)
for own in "$HOME/" "$(git config --global user.email)"; do
    if [ ${#own} -gt 6 ] && found=$(grep -rlF --exclude-dir=.git -- "$own" .); then echo "Особисті дані у файлах: $found" >&2; exit 1; fi
done
if tar --zstd -tvf assets/fonts.tar.zst | grep -qE "(^|[ /])$USER[ /]"; then echo "Ім'я користувача в assets/fonts.tar.zst" >&2; exit 1; fi
echo "Секретів не знайдено"
