import QtQuick
import QtQuick.Window
import "devices"

/** One camera on the whole screen. The popup closes when it opens, so it stands on its own. */
Window {
	id: cameraWindow

	required property Devices devices
	required property string deviceId

	title: devices.lookOf(deviceId, devices.revision).name
	color: "black"
	transientParent: null
	visibility: Window.FullScreen
	Component.onCompleted: requestActivate()

	Shortcut {
		sequences: [StandardKey.Cancel]
		onActivated: cameraWindow.close()
	}

	CameraView {
		anchors.fill: parent
		devices: cameraWindow.devices
		deviceId: cameraWindow.deviceId
		isFullScreen: true
		onFullScreenToggled: cameraWindow.close()
	}
}
