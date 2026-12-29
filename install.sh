#!/usr/bin/env bash
# Installs Home Assistant Tray for this user, or updates it.
#
#   install.sh            installs the latest release
#   install.sh PACKAGE    installs a package from this computer

set -euo pipefail

widget=se.hezkore.home-assistant-tray
release=https://github.com/Hezkore/home-assistant-tray/releases/latest/download/home-assistant-tray.plasmoid
oldest_plasma=6.4
cache=${XDG_CACHE_HOME:-$HOME/.cache}

fail() {
	echo "$1" >&2
	exit 1
}

has() {
	command -v "$1" >/dev/null
}

has_qt() {
	compgen -G "/usr/lib*/qt6/qml/$1/qmldir" >/dev/null || compgen -G "/usr/lib/*/qt6/qml/$1/qmldir" >/dev/null
}

# QtWebSockets connects to the home, and QtMultimedia plays its cameras and the voice of its assistant
install_qt() {
	echo "Installing the Qt packages that the widget uses"
	# shellcheck source=/dev/null
	case " $(. /etc/os-release && echo "$ID ${ID_LIKE:-}") " in
		*" arch "*) sudo pacman -S --needed --noconfirm qt6-websockets qt6-multimedia ;;
		*" debian "*) sudo apt-get install --yes qml6-module-qtwebsockets qml6-module-qtmultimedia ;;
		*" fedora "*) sudo dnf install --assumeyes qt6-qtwebsockets-devel qt6-qtmultimedia ;;
		*" suse "*) sudo zypper --non-interactive install qt6-websockets-imports qt6-multimedia-imports ;;
	esac || true
	has_qt QtWebSockets || fail "Install QtWebSockets for QML with your package manager, then run this again."
}

check_plasma() {
	local version

	if ! has kpackagetool6 || ! has plasmashell; then
		fail "Home Assistant Tray needs KDE Plasma $oldest_plasma or newer."
	fi
	version=$(plasmashell --version | cut --delimiter=' ' --fields=2)
	if ! printf '%s\n' "$oldest_plasma" "$version" | sort --check=quiet --version-sort; then
		fail "Home Assistant Tray needs KDE Plasma $oldest_plasma or newer, and this is $version."
	fi
}

install_widget() {
	if kpackagetool6 --type Plasma/Applet --show "$widget" >/dev/null 2>&1; then
		# kpackagetool6 updates by removing first, and Plasma deletes the settings of a widget when it hears that over D-Bus
		DBUS_SESSION_BUS_ADDRESS=disabled: kpackagetool6 --type Plasma/Applet --upgrade "$1"
		# Plasma keeps the old version in memory
		if systemctl --user --quiet is-active plasma-plasmashell.service 2>/dev/null; then
			systemctl --user restart plasma-plasmashell.service
		else
			echo "Log out and in again to get the new version."
		fi
	else
		kpackagetool6 --type Plasma/Applet --install "$1"
	fi
}

# Everything runs from one function, so a download of this script that was cut off runs nothing
main() {
	local package=${1:-}

	check_plasma
	has python3 || fail "Install Python 3 with your package manager, then run this again."
	if ! has_qt QtWebSockets || ! has_qt QtMultimedia; then
		install_qt
	fi
	if [ -z "$package" ]; then
		mkdir -p "$cache"
		package=$cache/home-assistant-tray.plasmoid
		curl --fail --silent --show-error --location --output "$package" "$release" || fail "The download failed."
	fi
	install_widget "$package"
	echo "Done. Open the arrow in your system tray, and choose Home Assistant Tray to connect."
}

main "$@"
