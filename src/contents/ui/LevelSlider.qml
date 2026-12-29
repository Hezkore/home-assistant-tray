import QtQuick
import org.kde.plasma.components as PlasmaComponents

/** Sets the brightness of a lamp or the speed of a fan. In a list, the wheel scrolls the list, so nobody dims a lamp on the way past it. */
PlasmaComponents.Slider {
	id: slider

	required property int steps
	required property int level
	property Flickable list: null
	readonly property int wheelNotch: 120
	readonly property int notchDistance: Application.styleHints.wheelScrollLines * 20

	signal chosen(int level)

	to: steps
	stepSize: 1
	snapMode: PlasmaComponents.Slider.SnapAlways
	value: level
	onMoved: chosen(value)
	// The home still tells of older steps while a person drags
	onPressedChanged: value = pressed ? value : Qt.binding(() => slider.level)

	MouseArea {
		anchors.fill: parent
		enabled: slider.list !== null
		acceptedButtons: Qt.NoButton
		onWheel: wheel => {
			slider.list.contentY -= wheel.angleDelta.y / slider.wheelNotch * slider.notchDistance
			slider.list.returnToBounds()
		}
	}
}
