import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import "devices"

/** A device in the tree, with its switch, slider or value. */
PlasmaComponents.ItemDelegate {
	id: row

	required property Devices devices
	required property string deviceId
	required property Flickable list
	readonly property var look: devices.lookOf(deviceId, devices.revision)

	function activate(): void {
		if (look.isSwitch && look.isAvailable)
			devices.turn(deviceId, !look.isOn)
		else if (look.picture)
			devices.openedDevice = deviceId
	}

	highlighted: activeFocus
	hoverEnabled: look.picture !== ""
	down: hoverEnabled && pressed
	onClicked: {
		if (look.picture)
			activate()
	}

	Keys.forwardTo: controls.slider ? [controls.slider] : []
	KeyNavigation.tab: controls.firstItem
	Keys.onSpacePressed: activate()
	Keys.onReturnPressed: activate()
	Keys.onEnterPressed: activate()

	contentItem: ColumnLayout {
		spacing: 0

		RowLayout {
			Layout.leftMargin: Kirigami.Units.gridUnit
			spacing: Kirigami.Units.largeSpacing

			PlasmaComponents.Label {
				Layout.fillWidth: true
				text: row.look.name
				textFormat: Text.PlainText
				elide: Text.ElideRight
				opacity: row.look.isAvailable ? 1 : 0.6
			}

			PlasmaComponents.Label {
				Layout.maximumWidth: row.width / 2
				visible: !row.look.isSwitch || !row.look.isKnown || (row.look.isOn && row.look.slider !== null)
				text: row.look.text
				textFormat: Text.PlainText
				elide: Text.ElideRight
				opacity: 0.6
				// Digits of one width, so a percentage stands still while it changes
				font.features: ({tnum: 1})
			}

			ItemSwitch {
				visible: row.look.isSwitch
				devices: row.devices
				itemId: row.deviceId
				look: row.look
			}
		}

		DeviceControls {
			id: controls
			Layout.fillWidth: true
			Layout.leftMargin: Kirigami.Units.gridUnit
			devices: row.devices
			deviceId: row.deviceId
			look: row.look
			list: row.list
		}
	}
}
