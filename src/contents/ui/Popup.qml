import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid
import "assist"
import "connection"
import "devices"

PlasmaExtras.Representation {
	id: popup

	required property Connection connection
	required property SignIn signIn
	required property Devices devices
	required property Assist assist
	required property Kirigami.Action backAction

	readonly property bool isAtHome: signIn.step === SignIn.Step.Idle && connection.status === Connection.Status.Connected && devices.isLoaded
	readonly property string homeName: Plasmoid.configuration.homeName

	readonly property var screens: ({
		[Connection.Status.SignedOut]: {
			icon: "user-home-symbolic",
			text: i18n("Connect to your home"),
			action: connectAction,
		},
		[Connection.Status.Connecting]: {
			icon: "user-home-symbolic",
			text: i18n("Connecting to %1", homeName),
			isBusy: true,
		},
		[Connection.Status.Connected]: {
			icon: "user-home-symbolic",
			text: i18n("Loading %1", homeName),
			isBusy: true,
		},
		[Connection.Status.Unreachable]: {
			icon: "network-disconnect",
			text: i18n("%1 does not answer", homeName),
			explanation: Plasmoid.configuration.externalAddress
				? i18n("It connects again by itself when it can.")
				: i18n("It connects again by itself when it can. To connect from other networks, open Home Assistant, go to Settings, System, Network, and set an Internet address that starts with https."),
			action: retryAction,
		},
		[Connection.Status.OtherDevice]: {
			icon: "dialog-warning",
			text: i18n("Another device has the address of %1", homeName),
			explanation: i18n("Log in again if this is your home."),
			action: loginAction,
		},
		[Connection.Status.LoginNeeded]: {
			icon: "dialog-password",
			text: i18n("Log in to %1 again", homeName),
			action: loginAction,
		},
		[Connection.Status.WalletLocked]: {
			icon: "dialog-password",
			text: i18n("KDE Wallet is locked"),
			explanation: i18n("It keeps the login to %1.", homeName),
			action: unlockAction,
			otherAction: loginAction,
		},
	})

	readonly property var checkingScreen: ({
		icon: "user-home-symbolic",
		text: i18n("Connecting to %1", signIn.address),
		isBusy: true,
		action: cancelAction,
	})

	readonly property var browserScreen: ({
		icon: "internet-web-browser-symbolic",
		text: i18n("Log in with your browser"),
		explanation: signIn.address,
		isBusy: true,
		action: openAgainAction,
		otherAction: cancelAction,
	})

	readonly property var missingPackageScreen: ({
		icon: "package-broken",
		text: i18n("A Qt package is missing"),
		explanation: i18n("Install QtWebSockets for QML, then log out and in again. The package is called qt6-websockets on Arch, qt6-qtwebsockets-devel on Fedora, qml6-module-qtwebsockets on Debian and Ubuntu, and qt6-websockets-imports on openSUSE."),
	})

	readonly property var screen: {
		if (connection.isQtWebSocketsMissing)
			return missingPackageScreen
		if (signIn.step === SignIn.Step.Checking)
			return checkingScreen
		if (signIn.step === SignIn.Step.InBrowser)
			return browserScreen
		return screens[connection.status]
	}

	collapseMarginsHint: true

	Keys.onEscapePressed: event => {
		event.accepted = backAction.enabled
		backAction.trigger()
	}

	QQC2.Action {
		id: connectAction
		text: i18n("Connect")
		icon.name: "network-connect"
		onTriggered: popup.signIn.choose()
	}

	QQC2.Action {
		id: retryAction
		text: i18n("Try Again")
		icon.name: "view-refresh"
		onTriggered: popup.connection.connectHome()
	}

	QQC2.Action {
		id: unlockAction
		text: i18n("Unlock")
		icon.name: "unlock"
		onTriggered: popup.connection.readLogin()
	}

	QQC2.Action {
		id: loginAction
		text: i18n("Log In")
		icon.name: "system-log-in"
		onTriggered: popup.signIn.use(Plasmoid.configuration.address)
	}

	QQC2.Action {
		id: openAgainAction
		text: i18n("Open the Page Again")
		icon.name: "internet-web-browser"
		onTriggered: popup.signIn.openLoginPage()
	}

	QQC2.Action {
		id: cancelAction
		text: i18n("Cancel")
		icon.name: "dialog-cancel"
		onTriggered: popup.signIn.cancel()
	}

	PlasmaExtras.PlaceholderMessage {
		anchors.centerIn: parent
		width: parent.width - Kirigami.Units.gridUnit * 4
		visible: !serverList.visible && !popup.isAtHome
		iconName: popup.screen.icon
		text: popup.screen.text
		explanation: popup.screen.explanation ?? ""
		helpfulAction: popup.screen.action ?? null

		PlasmaComponents.Button {
			Layout.alignment: Qt.AlignHCenter
			visible: action !== null
			action: popup.screen.otherAction ?? null
		}

		PlasmaComponents.BusyIndicator {
			Layout.alignment: Qt.AlignHCenter
			visible: popup.screen.isBusy === true
		}
	}

	HomeScreen {
		id: homeScreen
		anchors.fill: parent
		visible: popup.isAtHome && !popup.assist.isOpen && !popup.devices.isDeviceOpen
		devices: popup.devices
		assist: popup.assist
	}

	DeviceScreen {
		anchors.fill: parent
		visible: popup.isAtHome && !popup.assist.isOpen && popup.devices.isDeviceOpen
		devices: popup.devices
		onClosed: popup.backAction.trigger()
	}

	AssistScreen {
		anchors.fill: parent
		visible: popup.isAtHome && popup.assist.isOpen
		assist: popup.assist
		onClosed: popup.backAction.trigger()
	}

	// Above the lists, which take every button of the mouse that reaches them
	MouseArea {
		anchors.fill: parent
		visible: popup.isAtHome
		acceptedButtons: Qt.BackButton
		onClicked: popup.backAction.trigger()
	}

	ServerList {
		id: serverList
		anchors.fill: parent
		visible: popup.signIn.step === SignIn.Step.Choosing && !popup.connection.isQtWebSocketsMissing
		signIn: popup.signIn
	}
}
