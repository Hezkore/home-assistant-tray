import QtQuick
import "devices"

/** The name of a room, of all its lights or of one device, with a switch when it has one. */
HeadingRow {
	id: row

	required property Devices devices
	required property string roomId
	readonly property var look: devices.lookOf(roomId, devices.revision)

	function activate(): void {
		if (look.isSwitch)
			devices.turn(roomId, !look.isOn)
		else
			clicked()
	}

	name: look.name
	detail: look.text

	Keys.onSpacePressed: activate()
	Keys.onReturnPressed: activate()
	Keys.onEnterPressed: activate()

	trailing: ItemSwitch {
		visible: row.look.isSwitch
		devices: row.devices
		itemId: row.roomId
		look: row.look
	}
}
