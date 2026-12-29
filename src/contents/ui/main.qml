import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "assist"
import "connection"
import "devices"

PlasmoidItem {
	id: root

	Plasmoid.icon: "user-home-symbolic"
	Plasmoid.status: Plasmoid.configuration.address ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
	toolTipSubText: home.status === Connection.Status.Connected
		? i18n("Connected to %1", Plasmoid.configuration.homeName)
		: i18n("Not connected")

	/** Goes back one step. The arrow in the heading of the tray does it too, before it leaves the widget. */
	readonly property Kirigami.Action backAction: Kirigami.Action {
		enabled: homeAssist.isOpen || homeDevices.canGoBack
		onTriggered: {
			if (homeAssist.isOpen)
				homeAssist.isOpen = false
			else
				homeDevices.goBack()
		}
	}

	function writeToAssist(): void {
		homeAssist.isOpen = true
		root.expanded = true
	}

	/** The second time, it asks what was said until then. */
	function speakToAssist(): void {
		if (homeAssist.isListening) {
			homeAssist.stopListening()
			return
		}
		writeToAssist()
		if (homeAssist.canHear)
			homeAssist.listen()
	}

	Plasmoid.contextualActions: [
		PlasmaCore.Action {
			id: writeAction
			text: i18n("Write to Assist")
			icon.name: "dialog-messages-symbolic"
			priority: PlasmaCore.Action.HighPriority
			visible: homeAssist.isAvailable
			checkable: true
			checked: homeAssist.isOpen
			onTriggered: {
				if (homeAssist.isOpen)
					homeAssist.isOpen = false
				else
					root.writeToAssist()
			}
		},
		PlasmaCore.Action {
			id: speakAction
			text: i18n("Speak to Assist")
			icon.name: "microphone-sensitivity-high-symbolic"
			priority: PlasmaCore.Action.HighPriority
			visible: homeAssist.canHear
			checkable: true
			checked: homeAssist.isListening
			onTriggered: root.speakToAssist()
		}
	]

	fullRepresentation: Popup {
		connection: home
		signIn: homeSignIn
		devices: homeDevices
		assist: homeAssist
		backAction: root.backAction
	}

	onExpandedChanged: {
		if (!root.expanded)
			homeAssist.isOpen = false
		if (root.expanded && home.status === Connection.Status.Unreachable)
			home.connectHome()
		if (homeSignIn.step !== SignIn.Step.Choosing)
			return
		if (root.expanded)
			homeSignIn.search()
		else
			homeSignIn.cancel()
	}

	Connection {
		id: home
		onStatusChanged: {
			if (status === Connection.Status.Connected)
				homeSignIn.cancel()
		}
	}

	Devices {
		id: homeDevices
		connection: home
		isWatched: root.expanded
	}

	Assist {
		id: homeAssist
		connection: home
		isPopupOpen: root.expanded
	}

	Loader {
		active: homeDevices.fullScreenCamera !== ""
		sourceComponent: CameraWindow {
			devices: homeDevices
			deviceId: homeDevices.fullScreenCamera
			onClosing: homeDevices.fullScreenCamera = ""
		}
	}

	GlobalShortcuts {
		texts: ({write: writeAction.text, speak: speakAction.text})
		onPressed: name => {
			if (name === "speak")
				root.speakToAssist()
			else
				root.writeToAssist()
		}
	}

	SignIn {
		id: homeSignIn
		onSignedIn: (address, login) => home.signIn(address, login)
	}
}
