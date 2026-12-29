import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

/** A device as a card. A click switches it, and its color tells that it is on. A camera shows its picture, and a click makes it large. */
ItemCard {
	id: card

	required property Flickable list

	showClickFeedback: (look.isSwitch || look.picture !== "") && look.isAvailable
	highlighted: look.isSwitch && look.isOn
	onClicked: {
		if (!showClickFeedback)
			return
		if (look.isSwitch)
			devices.turn(itemId, !look.isOn)
		else
			devices.openedDevice = itemId
	}

	// The popup of the system tray takes the Tab key for its own buttons
	KeyNavigation.tab: controls.firstItem

	contentItem: ColumnLayout {
		spacing: 0
		opacity: card.look.isAvailable ? 1 : 0.6

		Loader {
			Layout.fillWidth: true
			Layout.bottomMargin: Kirigami.Units.smallSpacing
			visible: active
			active: card.look.picture !== ""

			sourceComponent: CameraPicture {
				implicitHeight: Math.min(width * 9 / 16, Kirigami.Units.gridUnit * 12)
				address: card.look.picture
				fillMode: Image.PreserveAspectCrop
			}
		}

		RowLayout {
			spacing: Kirigami.Units.largeSpacing

			HomeIcon {
				drawing: card.devices.icons.drawingOf(card.look.icon)
				color: card.look.isActive ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
				opacity: card.look.isActive ? 1 : 0.6
			}

			ColumnLayout {
				spacing: 0

				PlasmaComponents.Label {
					Layout.fillWidth: true
					text: card.look.name
					textFormat: Text.PlainText
					wrapMode: Text.Wrap
					maximumLineCount: 2
					elide: Text.ElideRight
				}

				PlasmaComponents.Label {
					Layout.fillWidth: true
					visible: text !== ""
					text: card.look.text
					textFormat: Text.PlainText
					elide: Text.ElideRight
					opacity: card.look.isActive ? 0.8 : 0.6
					// Digits of one width, so a percentage stands still while it changes
					font.features: ({tnum: 1})
				}
			}
		}

		Item {
			Layout.fillHeight: true
		}

		DeviceControls {
			id: controls
			Layout.fillWidth: true
			Layout.topMargin: Kirigami.Units.smallSpacing
			devices: card.devices
			deviceId: card.itemId
			look: card.look
			list: card.list
		}
	}
}
