import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import "connection"

ColumnLayout {
	id: serverList

	required property SignIn signIn

	spacing: 0

	PlasmaComponents.ScrollView {
		Layout.fillWidth: true
		Layout.fillHeight: true
		contentWidth: availableWidth - list.leftMargin - list.rightMargin

		contentItem: ListView {
			id: list
			clip: true
			model: serverList.signIn.servers
			topMargin: Kirigami.Units.smallSpacing * 2
			bottomMargin: topMargin
			leftMargin: topMargin
			rightMargin: topMargin
			spacing: Kirigami.Units.smallSpacing
			header: PlasmaExtras.ListSectionHeader {
				width: list.width - list.leftMargin - list.rightMargin
				text: i18n("Homes on your network")

				PlasmaComponents.BusyIndicator {
					implicitHeight: Kirigami.Units.iconSizes.small
					implicitWidth: implicitHeight
					running: serverList.signIn.isSearching
				}
			}

			delegate: PlasmaComponents.ItemDelegate {
				id: server

				required property string name
				required property string address

				width: list.width - list.leftMargin - list.rightMargin
				onClicked: serverList.signIn.use(address)

				contentItem: RowLayout {
					spacing: Kirigami.Units.smallSpacing

					Kirigami.IconTitleSubtitle {
						Layout.fillWidth: true
						icon.name: "user-home-symbolic"
						icon.width: Kirigami.Units.iconSizes.medium
						icon.height: Kirigami.Units.iconSizes.medium
						title: server.name || "Home Assistant"
						subtitle: server.address
						textFormat: Text.PlainText
					}

					Kirigami.Icon {
						Layout.preferredWidth: Kirigami.Units.iconSizes.small
						Layout.preferredHeight: Kirigami.Units.iconSizes.small
						source: server.mirrored ? "go-previous-symbolic" : "go-next-symbolic"
					}
				}
			}

			PlasmaExtras.PlaceholderMessage {
				anchors.centerIn: parent
				width: parent.width - Kirigami.Units.gridUnit * 4
				visible: list.count === 0 && !serverList.signIn.isSearching
				text: i18n("No Home Assistant found")
			}
		}
	}

	AddressProblem {
		Layout.fillWidth: true
		Layout.margins: Kirigami.Units.smallSpacing
		problem: serverList.signIn.problem
		address: serverList.signIn.address
	}

	PlasmaExtras.PlasmoidHeading {
		Layout.fillWidth: true
		position: PlasmaComponents.ToolBar.Footer
		topPadding: Kirigami.Units.smallSpacing
		bottomPadding: Kirigami.Units.smallSpacing
		leftPadding: Kirigami.Units.smallSpacing
		rightPadding: Kirigami.Units.smallSpacing

		contentItem: RowLayout {
			PlasmaComponents.TextField {
				id: addressField
				Layout.fillWidth: true
				placeholderText: i18n("Or type an address, such as 192.168.1.5")
				inputMethodHints: Qt.ImhUrlCharactersOnly
				onAccepted: connectButton.clicked()
			}

			PlasmaComponents.Button {
				id: connectButton
				text: i18n("Connect")
				icon.name: "network-connect"
				enabled: addressField.text.trim().length > 0
				onClicked: {
					if (enabled)
						serverList.signIn.use(addressField.text)
				}
			}
		}
	}
}
