import QtQuick
import org.kde.kirigami as Kirigami

/** The newest picture of a camera. */
Rectangle {
	id: cameraPicture

	required property string address
	property alias fillMode: image.fillMode
	readonly property size pictureSize: Qt.size(image.implicitWidth, image.implicitHeight)
	property int count: 0

	radius: Kirigami.Units.cornerRadius
	color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
	clip: true

	Kirigami.Icon {
		anchors.centerIn: parent
		width: Kirigami.Units.iconSizes.medium
		height: width
		visible: image.status === Image.Error
		source: "camera-off-symbolic"
		opacity: 0.6
	}

	Image {
		id: image
		anchors.fill: parent
		source: `${cameraPicture.address}&count=${cameraPicture.count}`
		visible: status !== Image.Error
		fillMode: Image.PreserveAspectFit
		cache: false
		retainWhileLoading: true
	}

	// As often as Home Assistant's own pages do it
	Timer {
		interval: 10000
		running: cameraPicture.visible
		repeat: true
		onTriggered: cameraPicture.count++
	}
}
