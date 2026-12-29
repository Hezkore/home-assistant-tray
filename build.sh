#!/bin/sh
# Makes the widget's package, home-assistant-tray.plasmoid
#
#   ./build.sh
#   ./build.sh install    also installs it for this user, or updates it

set -e
cd "$(dirname "$0")"
package=$PWD/home-assistant-tray.plasmoid

# Where Plasma looks for the texts of a widget in the language of the desktop
rm -rf src/contents/locale
for language in translations/*.po; do
	folder=src/contents/locale/$(basename "$language" .po)/LC_MESSAGES
	mkdir -p "$folder"
	msgfmt --check --output-file="$folder/plasma_applet_se.hezkore.home-assistant-tray.mo" "$language"
done

# Without this, zip adds to an older package and keeps the files that are gone
rm -f "$package"
(cd src && zip --quiet --recurse-paths "$package" metadata.json contents)
zip --quiet "$package" LICENSE

if [ "$1" = install ]; then
	./install.sh "$package"
fi
