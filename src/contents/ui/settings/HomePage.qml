import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import ".."
import "../connection"

KCM.SimpleKCM {
	id: page

	property alias cfg_address: addressField.text
	property alias cfg_isTree: treeButton.checked
	property alias cfg_isConversationClearedOnClose: conversationBox.checked
	property string foundAddress
	readonly property bool isSignedIn: Plasmoid.configuration.address !== ""

	/** Plasma calls this before it saves the address. */
	function saveConfig(): void {
		addressField.text = foundAddress || addressField.text.trim() || Plasmoid.configuration.address
	}

	AddressCheck {
		id: check
		onFound: address => {
			page.foundAddress = address
			addressProblem.problem = AddressCheck.Problem.None
		}
		onNotFound: problem => addressProblem.problem = problem
	}

	Kirigami.PlaceholderMessage {
		anchors.centerIn: parent
		visible: !page.isSignedIn
		icon.name: "user-home-symbolic"
		text: i18n("Not connected")
		explanation: i18n("Open the widget and press Connect.")
	}

	Kirigami.FormLayout {
		visible: page.isSignedIn

		QQC2.Label {
			Kirigami.FormData.label: i18n("Name:")
			text: Plasmoid.configuration.homeName
			textFormat: Text.PlainText
		}

		QQC2.TextField {
			id: addressField
			Kirigami.FormData.label: i18n("Address:")
			Layout.fillWidth: true
			onTextEdited: {
				page.foundAddress = ""
				check.start(text)
			}
		}

		QQC2.Button {
			text: i18n("Sign Out")
			icon.name: "system-log-out"
			onClicked: Plasmoid.configuration.isSignOutRequested = true
		}

		QQC2.RadioButton {
			Kirigami.FormData.label: i18n("Layout:")
			text: i18n("Cards")
			checked: !treeButton.checked
		}

		QQC2.RadioButton {
			id: treeButton
			text: i18n("Tree")
		}

		QQC2.CheckBox {
			id: conversationBox
			Kirigami.FormData.label: i18n("Assist:")
			text: i18n("Clear the conversation when the popup closes")
		}

		QQC2.Button {
			text: i18n("Set Shortcuts...")
			icon.name: "preferences-desktop-keyboard-shortcut"
			onClicked: KCM.KCMLauncher.openSystemSettings("kcm_keys", [Plasmoid.pluginName])
		}

		AddressProblem {
			id: addressProblem
			Layout.fillWidth: true
			address: addressField.text
		}

		Kirigami.InlineMessage {
			Layout.fillWidth: true
			type: Kirigami.MessageType.Information
			visible: !Plasmoid.configuration.isLoginStored
			text: i18n("KDE Wallet does not keep the login, so you log in again after a restart.")
		}
	}
}
