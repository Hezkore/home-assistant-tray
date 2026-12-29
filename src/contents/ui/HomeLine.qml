import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "devices"

/** One line of the list: a room above its devices, a device in the tree, or cards side by side. */
FocusScope {
	id: line

	required property string itemId
	required property string kind
	required property bool isOpen
	required property int columns
	required property string cardIds
	required property Devices devices
	required property Flickable list

	/** The column that the arrow keys are in, which stays the same from line to line. */
	required property int column

	signal columnChosen(int column)

	implicitHeight: content.implicitHeight

	Loader {
		id: content
		width: parent.width
		focus: true
		sourceComponent: {
			if (line.kind === "heading")
				return room
			return line.devices.isTree ? row : cards
		}
	}

	Component {
		id: room

		RoomRow {
			focus: true
			devices: line.devices
			roomId: line.itemId
			// Only the tree of the home has rooms to open and close
			trailingIcon: !line.devices.isHome ? "" : line.isOpen ? "collapse" : "expand"
			onClicked: {
				if (canClick)
					line.devices.toggleRoom(roomId)
			}
		}
	}

	Component {
		id: row

		DeviceRow {
			focus: true
			devices: line.devices
			deviceId: line.itemId
			list: line.list
		}
	}

	Component {
		id: cards

		RowLayout {
			id: cardRow

			readonly property var ids: line.cardIds.split(" ")
			readonly property int focusedIndex: Math.min(line.column, ids.length - 1)

			spacing: Kirigami.Units.smallSpacing
			uniformCellSizes: true

			Keys.onLeftPressed: line.columnChosen(Math.max(focusedIndex - 1, 0))
			Keys.onRightPressed: line.columnChosen(Math.min(focusedIndex + 1, ids.length - 1))

			Repeater {
				model: cardRow.ids

				delegate: line.kind === "room" ? roomCard : deviceCard
			}

			// Keeps the last card of a room as wide as the others
			Repeater {
				model: line.columns - cardRow.ids.length

				delegate: Item {
					Layout.fillWidth: true
				}
			}

			Component {
				id: roomCard

				RoomCard {
					required property int index
					required property string modelData

					Layout.fillWidth: true
					Layout.fillHeight: true
					focus: index === cardRow.focusedIndex
					devices: line.devices
					itemId: modelData
				}
			}

			Component {
				id: deviceCard

				DeviceCard {
					required property int index
					required property string modelData

					Layout.fillWidth: true
					Layout.fillHeight: true
					focus: index === cardRow.focusedIndex
					devices: line.devices
					itemId: modelData
					list: line.list
				}
			}
		}
	}
}
