import QtQuick
import org.kde.kirigami as Kirigami
import "devices"

/** What the card of a room and the card of a device share. */
Kirigami.AbstractCard {
	id: card

	required property Devices devices
	required property string itemId
	readonly property var look: devices.lookOf(itemId, devices.revision)

	Accessible.name: look.name
	Accessible.description: look.text

	Keys.onSpacePressed: clicked()
	Keys.onReturnPressed: clicked()
	Keys.onEnterPressed: clicked()

	Rectangle {
		anchors.fill: parent
		visible: card.activeFocus
		color: "transparent"
		radius: Kirigami.Units.cornerRadius
		border.color: Kirigami.Theme.focusColor
		border.width: 2
	}
}
