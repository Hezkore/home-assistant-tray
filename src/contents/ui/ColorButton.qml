import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import "devices"

/** Shows the color of a lamp, and opens the page that sets it. */
PlasmaComponents.ToolButton {
	id: button

	required property Devices devices
	required property string deviceId
	required property var look
	readonly property var rgb: look.color?.rgb ?? null
	readonly property color lampColor: rgb ? Qt.rgba(...rgb, 1) : Kirigami.Theme.backgroundColor

	enabled: look.isAvailable
	focusPolicy: Qt.TabFocus
	text: i18n("Color")
	onClicked: devices.openedDevice = deviceId

	contentItem: Item {
		implicitWidth: Kirigami.Units.iconSizes.smallMedium
		implicitHeight: implicitWidth

		Rectangle {
			anchors.fill: parent
			radius: width / 2
			color: button.rgb ? button.lampColor : "transparent"
			border.color: Qt.alpha(Kirigami.Theme.textColor, 0.3)
			border.width: 1
		}

		HomeIcon {
			anchors.centerIn: parent
			width: Kirigami.Units.iconSizes.small
			height: width
			drawing: button.devices.icons.drawingOf("mdi:palette")
			color: Kirigami.ColorUtils.brightnessForColor(button.lampColor) === Kirigami.ColorUtils.Light ? "#000" : "#fff"
			opacity: 0.7
		}
	}

	PlasmaComponents.ToolTip {
		text: button.text
	}
}
