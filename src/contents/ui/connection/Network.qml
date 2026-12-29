import QtQuick
import org.kde.plasma.workspace.dbus as DBus

/** Tells when the computer is back on a network, such as after a sleep. */
Item {
	id: network

	readonly property string manager: "org.freedesktop.NetworkManager"
	readonly property int locallyConnectedState: 50

	signal returned()

	DBus.SignalWatcher {
		function dbusStateChanged(state): void {
			if ((state?.value ?? state) >= network.locallyConnectedState)
				network.returned()
		}
		function dbusCheckPermissions(): void {}
		function dbusDeviceAdded(): void {}
		function dbusDeviceRemoved(): void {}

		busType: DBus.BusType.System
		service: network.manager
		path: "/org/freedesktop/NetworkManager"
		iface: network.manager
	}

	DBus.SignalWatcher {
		function dbusPrepareForSleep(isGoingToSleep): void {
			if (!(isGoingToSleep?.value ?? isGoingToSleep))
				network.returned()
		}

		busType: DBus.BusType.System
		service: "org.freedesktop.login1"
		path: "/org/freedesktop/login1"
		iface: "org.freedesktop.login1.Manager"
	}
}
