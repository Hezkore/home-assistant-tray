import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasmoid
import "devices"

/** One camera, live as soon as its video comes. */
ColumnLayout {
	id: cameraView

	required property Devices devices
	required property string deviceId
	property bool isFullScreen: false
	readonly property bool isPlaying: video.item?.isPlaying === true
	readonly property bool isMuted: Plasmoid.configuration.isCameraMuted
	property bool needsBrowser: false
	property string problem: ""

	signal fullScreenToggled()

	Component.onCompleted: devices.findVideo(deviceId, ({addresses, needsBrowser}) => {
		cameraView.needsBrowser = needsBrowser
		if (needsBrowser)
			video.setSource("CameraBrowser.qml", {connection: devices.connection, deviceId})
		else
			video.setSource("CameraVideo.qml", {addresses})
	})

	Kirigami.InlineMessage {
		Layout.fillWidth: true
		visible: text !== ""
		text: cameraView.problem
	}

	Item {
		id: space
		Layout.fillWidth: true
		Layout.fillHeight: true

		Item {
			id: frame

			readonly property size shape: cameraView.isPlaying ? video.item.videoSize : picture.pictureSize
			readonly property real aspectRatio: shape.width > 0 && shape.height > 0 ? shape.width / shape.height : 16 / 9

			anchors.centerIn: parent
			width: Math.min(space.width, space.height * aspectRatio)
			height: width / aspectRatio

			CameraPicture {
				id: picture
				anchors.fill: parent
				visible: !cameraView.isPlaying
				color: "transparent"
				address: cameraView.devices.lookOf(cameraView.deviceId, cameraView.devices.revision).picture
			}

			Loader {
				id: video
				anchors.fill: parent
				opacity: cameraView.isPlaying ? 1 : 0
				onStatusChanged: {
					if (status === Loader.Error)
						cameraView.problem = i18n("Install %1 to see this camera live", cameraView.needsBrowser ? "Qt WebEngine" : "Qt Multimedia")
				}
			}

			Binding {
				target: video.item
				property: "isMuted"
				value: cameraView.isMuted
			}

			Connections {
				target: video.item

				function onFailed(): void {
					cameraView.problem = i18n("This camera gives no live video right now")
				}
			}

			PlasmaComponents.BusyIndicator {
				anchors.centerIn: parent
				running: !cameraView.isPlaying && cameraView.problem === ""
			}

			PictureLabel {
				anchors.top: parent.top
				anchors.left: parent.left
				visible: cameraView.isPlaying

				Rectangle {
					Layout.leftMargin: Kirigami.Units.smallSpacing
					implicitWidth: Kirigami.Units.smallSpacing * 2
					implicitHeight: implicitWidth
					radius: width / 2
					color: Kirigami.Theme.positiveTextColor
				}

				PlasmaComponents.Label {
					Layout.rightMargin: Kirigami.Units.smallSpacing
					text: i18nc("@info A camera shows what happens now", "Live")
					color: Kirigami.Theme.textColor
				}
			}

			PictureButton {
				anchors.bottom: parent.bottom
				anchors.left: parent.left
				visible: cameraView.isPlaying && video.item.hasSound
				iconName: cameraView.isMuted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
				text: cameraView.isMuted ? i18nc("@action:button", "Unmute") : i18nc("@action:button", "Mute")
				onClicked: Plasmoid.configuration.isCameraMuted = !cameraView.isMuted
			}

			PictureButton {
				anchors.bottom: parent.bottom
				anchors.right: parent.right
				visible: cameraView.isPlaying
				iconName: cameraView.isFullScreen ? "view-restore-symbolic" : "view-fullscreen-symbolic"
				text: cameraView.isFullScreen ? i18nc("@action:button", "Leave Full Screen") : i18nc("@action:button", "Full Screen")
				onClicked: cameraView.fullScreenToggled()
			}
		}
	}
}
