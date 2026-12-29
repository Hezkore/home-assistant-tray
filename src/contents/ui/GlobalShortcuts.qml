import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.dbus as DBus

/** Puts actions in the shortcut list of System Settings, where people choose the keys. No key is set at first. */
Item {
	id: shortcuts

	/** What each action is called in the list, by its name. */
	required property var texts

	readonly property string service: "org.kde.kglobalaccel"
	readonly property string component: Plasmoid.pluginName

	signal pressed(string name)

	function call(member: string, values: var, signature: string): void {
		DBus.SessionBus.asyncCall(
			{service, path: "/kglobalaccel", iface: "org.kde.KGlobalAccel", member, arguments: values, signature},
			() => {},
			reply => console.warn("The shortcuts do not work:", reply.error.message))
	}

	function idOf(name: string): var {
		return [component, name, Plasmoid.title, texts[name]]
	}

	function register(): void {
		const isPresent = 2

		for (const name in texts) {
			call("doRegister", [idOf(name)], "(as)")
			// Keeps the keys that the person chose before
			call("setShortcut", [idOf(name), [], isPresent], "(asaiu)")
		}
	}

	Component.onDestruction: {
		for (const name in texts)
			call("setInactive", [idOf(name)], "(as)")
	}

	DBus.DBusServiceWatcher {
		busType: DBus.BusType.Session
		watchedService: shortcuts.service
		onRegisteredChanged: {
			if (registered)
				shortcuts.register()
		}
	}

	DBus.SignalWatcher {
		function dbusglobalShortcutPressed(component, name): void {
			shortcuts.pressed(name?.value ?? name)
		}
		function dbusglobalShortcutRepeated(): void {}
		function dbusglobalShortcutReleased(): void {}

		busType: DBus.BusType.Session
		service: shortcuts.service
		path: "/component/" + shortcuts.component.replace(/\W/g, "_")
		iface: "org.kde.kglobalaccel.Component"
	}
}
