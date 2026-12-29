import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

/** A room as a card. A click goes into it. */
ItemCard {
	id: card

	showClickFeedback: true
	onClicked: devices.enteredRoom = itemId

	contentItem: ColumnLayout {
		spacing: 0

		HomeIcon {
			Layout.alignment: Qt.AlignHCenter
			Layout.topMargin: Kirigami.Units.smallSpacing
			Layout.bottomMargin: Kirigami.Units.smallSpacing
			implicitWidth: Kirigami.Units.iconSizes.medium
			drawing: card.devices.icons.drawingOf(card.look.icon)
			color: Kirigami.Theme.highlightColor
		}

		PlasmaComponents.Label {
			Layout.fillWidth: true
			horizontalAlignment: Text.AlignHCenter
			text: card.look.name
			textFormat: Text.PlainText
			wrapMode: Text.Wrap
			maximumLineCount: 2
			elide: Text.ElideRight
		}

		PlasmaComponents.Label {
			Layout.fillWidth: true
			horizontalAlignment: Text.AlignHCenter
			// Keeps its place in the rooms without a temperature, so all cards are as tall
			visible: card.devices.hasTemperatures
			text: card.look.text
			textFormat: Text.PlainText
			elide: Text.ElideRight
			opacity: 0.6
		}

		Item {
			Layout.fillHeight: true
		}
	}
}
