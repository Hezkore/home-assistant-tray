#!/bin/sh
# Brings the texts of the widget into ./translations/, where people translate them
#
#   ./translate.sh       updates every language
#   ./translate.sh fr    starts a language, such as French, and updates the others

set -e
cd "$(dirname "$0")"
texts=translations/texts.pot
trap 'rm -f "$texts"' EXIT

find src/contents -name '*.qml' | sort | xgettext --files-from=- --output="$texts" \
	--language=JavaScript --from-code=UTF-8 --add-location=file --package-name=home-assistant-tray --copyright-holder=Hezkore \
	-k -ki18n:1 -ki18nc:1c,2 -ki18np:1,2 -ki18ncp:1c,2,3

if [ -n "$1" ] && [ ! -e "translations/$1.po" ]; then
	msginit --no-translator --locale="$1" --input="$texts" --output-file="translations/$1.po"
fi
for language in translations/*.po; do
	msgmerge --quiet --update --backup=none --no-fuzzy-matching "$language" "$texts"
	msgattrib --no-obsolete --output-file="$language" "$language"
done
