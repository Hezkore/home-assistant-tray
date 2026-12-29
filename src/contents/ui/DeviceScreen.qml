import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "devices"

/** One device with all that has no place on its card. */
ColumnLayout {
	id: deviceScreen

	required property Devices devices
	readonly property int margin: Kirigami.Units.smallSpacing * 2

	signal closed()

	RoomRow {
		Layout.fillWidth: true
		Layout.margins: deviceScreen.margin
		Layout.bottomMargin: 0
		focusPolicy: Qt.NoFocus
		leadingIcon: mirrored ? "go-next" : "go-previous"
		devices: deviceScreen.devices
		roomId: deviceScreen.devices.openedDevice
		Accessible.name: i18n("Back")
		onClicked: deviceScreen.closed()
	}

	Loader {
		Layout.fillWidth: true
		Layout.fillHeight: true
		Layout.margins: deviceScreen.margin * 2
		Layout.topMargin: 0
		active: deviceScreen.visible
		focus: true
		sourceComponent: deviceScreen.devices.openedDevice.startsWith("camera.") ? camera : lamp
	}

	DeviceProblem {
		Layout.fillWidth: true
		Layout.margins: Kirigami.Units.smallSpacing
		devices: deviceScreen.devices
	}

	Component {
		id: camera

		CameraView {
			devices: deviceScreen.devices
			deviceId: deviceScreen.devices.openedDevice
			onFullScreenToggled: devices.showFullScreen(deviceId)
		}
	}

	Component {
		id: lamp

		LampPage {
			devices: deviceScreen.devices
			deviceId: deviceScreen.devices.openedDevice
		}
	}
}
