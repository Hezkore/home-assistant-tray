import QtQuick
import org.kde.plasma.components as PlasmaComponents
import "devices"

/** Switches a device, or all lights of a room. */
PlasmaComponents.Switch {
	id: itemSwitch

	required property Devices devices
	required property string itemId
	required property var look

	checked: look.isOn
	enabled: look.isAvailable
	focusPolicy: Qt.NoFocus
	Accessible.name: look.name

	onToggled: {
		devices.turn(itemId, !look.isOn)
		// A click ends the binding, and the home can still refuse
		checked = Qt.binding(() => itemSwitch.look.isOn)
	}
}
