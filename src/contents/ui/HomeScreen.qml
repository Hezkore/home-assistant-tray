import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import "assist"
import "devices"

/** The rooms and devices of the home, with a search above them and tabs below. The search also takes a question for the assistant. */
ColumnLayout {
	id: homeScreen

	required property Devices devices
	required property Assist assist

	/** The room that the list showed before it changed, so the way back ends at its card. */
	property string shownRoom
	readonly property var tabNames: ({
		home: i18nc("@title:tab A short word, since all tabs are side by side", "Home"),
		lights: i18nc("@title:tab A short word, since all tabs are side by side", "Lights"),
		climate: i18nc("@title:tab A short word, since all tabs are side by side", "Climate"),
		security: i18nc("@title:tab A short word, since all tabs are side by side", "Security"),
		media: i18nc("@title:tab A short word, since all tabs are side by side", "Media"),
	})

	function columnsOf(narrowestCard: int): int {
		return Math.max(1, Math.floor(width / narrowestCard))
	}

	function askAssist(): void {
		const question = devices.query.trim()

		if (!question || !assist.isAvailable)
			return
		devices.query = ""
		assist.askAnew(question)
	}

	spacing: 0
	onVisibleChanged: {
		if (visible)
			searchField.forceActiveFocus()
	}

	Shortcut {
		enabled: homeScreen.visible
		sequences: ["Ctrl+Tab", "Ctrl+PgDown"]
		onActivated: tabBar.incrementCurrentIndex()
	}

	Shortcut {
		enabled: homeScreen.visible
		sequences: ["Ctrl+Shift+Tab", "Ctrl+PgUp"]
		onActivated: tabBar.decrementCurrentIndex()
	}

	Binding {
		target: homeScreen.devices
		property: "roomColumns"
		value: homeScreen.columnsOf(Kirigami.Units.gridUnit * 7)
	}

	Binding {
		target: homeScreen.devices
		property: "deviceColumns"
		value: homeScreen.columnsOf(Kirigami.Units.gridUnit * 10)
	}

	// Without an assistant, the field keeps the hint that Plasma gives it
	Binding {
		target: searchField
		property: "placeholderText"
		value: i18nc("@info:placeholder", "Search or ask Assist...")
		when: homeScreen.assist.isAvailable
	}

	Connections {
		function onIsWatchedChanged(): void {
			homeList.startOver()
			if (homeScreen.devices.isWatched && homeScreen.visible)
				searchField.forceActiveFocus()
		}

		function onEnteredRoomChanged(): void {
			homeList.startOver()
			homeList.showCard(homeScreen.shownRoom)
			homeScreen.shownRoom = homeScreen.devices.enteredRoom
		}

		function onTabChanged(): void {
			homeList.startOver()
		}

		target: homeScreen.devices
	}

	PlasmaExtras.PlasmoidHeading {
		Layout.fillWidth: true
		topPadding: Kirigami.Units.smallSpacing
		bottomPadding: Kirigami.Units.smallSpacing
		leftPadding: Kirigami.Units.smallSpacing
		rightPadding: Kirigami.Units.smallSpacing

		contentItem: PlasmaExtras.SearchField {
			id: searchField
			focus: !Kirigami.InputMethod.willShowOnActive
			text: homeScreen.devices.query
			onTextChanged: {
				homeScreen.devices.query = text
				homeList.positionViewAtBeginning()
			}
			onAccepted: homeScreen.askAssist()
			Keys.onDownPressed: {
				homeList.currentIndex = 0
				homeList.forceActiveFocus()
			}
		}
	}

	RoomRow {
		Layout.fillWidth: true
		Layout.margins: Kirigami.Units.smallSpacing * 2
		Layout.bottomMargin: 0
		visible: homeScreen.devices.isInRoom
		focusPolicy: Qt.NoFocus
		devices: homeScreen.devices
		roomId: homeScreen.devices.enteredRoom
		leadingIcon: mirrored ? "go-next" : "go-previous"
		Accessible.name: i18n("Back to all rooms")
		onClicked: homeScreen.devices.goBack()
	}

	PlasmaComponents.ScrollView {
		Layout.fillWidth: true
		Layout.fillHeight: true
		contentWidth: availableWidth - homeList.leftMargin - homeList.rightMargin
		PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff

		contentItem: ListView {
			id: homeList

			property int column: 0

			function startOver(): void {
				currentIndex = activeFocus ? 0 : -1
				column = 0
				positionViewAtBeginning()
			}

			function showCard(id: string): void {
				const row = homeScreen.devices.shownRows.findIndex(row => row.cardIds.split(" ").includes(id))

				if (row < 0)
					return
				currentIndex = row
				column = homeScreen.devices.shownRows[row].cardIds.split(" ").indexOf(id)
				positionViewAtIndex(row, ListView.Center)
			}

			clip: true
			model: homeScreen.devices.rows
			currentIndex: -1
			boundsBehavior: Flickable.StopAtBounds
			bottomMargin: Kirigami.Units.smallSpacing * 2
			leftMargin: bottomMargin
			rightMargin: bottomMargin
			spacing: Kirigami.Units.smallSpacing

			// A top margin would be skipped when the view goes to its beginning
			header: Item {
				implicitHeight: homeList.bottomMargin
			}

			section.property: "section"
			section.delegate: PlasmaExtras.ListSectionHeader {
				required property string section

				width: homeList.width - homeList.leftMargin - homeList.rightMargin
				height: visible ? implicitHeight : 0
				visible: section !== ""
				text: section
			}

			delegate: HomeLine {
				width: homeList.width - homeList.leftMargin - homeList.rightMargin
				devices: homeScreen.devices
				list: homeList
				column: homeList.column
				onColumnChosen: column => homeList.column = column
			}

			Keys.onDownPressed: event => {
				event.accepted = currentIndex === count - 1
				if (event.accepted)
					tabBar.forceActiveFocus()
			}
			Keys.onUpPressed: event => {
				event.accepted = currentIndex <= 0
				if (event.accepted) {
					currentIndex = -1
					searchField.forceActiveFocus()
				}
			}

			PlasmaExtras.PlaceholderMessage {
				anchors.centerIn: parent
				width: parent.width - Kirigami.Units.gridUnit * 4
				visible: homeList.count === 0
				iconName: "edit-none"
				text: searchField.text ? i18n("No matches") : i18n("Your home has no devices yet")
				explanation: searchField.text && homeScreen.assist.isAvailable ? i18n("Press Enter to ask Assist.") : ""
			}
		}
	}

	DeviceProblem {
		Layout.fillWidth: true
		Layout.margins: Kirigami.Units.smallSpacing
		devices: homeScreen.devices
	}

	PlasmaExtras.PlasmoidHeading {
		Layout.fillWidth: true
		position: PlasmaComponents.ToolBar.Footer
		visible: homeScreen.devices.tabs.length > 1

		contentItem: PlasmaComponents.TabBar {
			id: tabBar
			implicitWidth: 0
			position: PlasmaComponents.TabBar.Footer
			currentIndex: homeScreen.devices.tabs.indexOf(homeScreen.devices.tab)

			Keys.onUpPressed: {
				homeList.currentIndex = homeList.count - 1
				homeList.forceActiveFocus()
			}

			Repeater {
				model: homeScreen.devices.tabs

				delegate: PlasmaComponents.TabButton {
					required property string modelData

					text: homeScreen.tabNames[modelData]
					focusPolicy: Qt.NoFocus
					onCheckedChanged: {
						if (checked)
							homeScreen.devices.tab = modelData
					}
					onClicked: {
						homeScreen.devices.query = ""
						if (modelData === "home")
							homeScreen.devices.goHome()
					}
				}
			}
		}
	}
}
