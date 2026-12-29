import QtQuick

/** A round mark of a color, which shows on every color. */
Rectangle {
	height: width
	radius: width / 2
	border.color: "#fff"
	border.width: 2

	Rectangle {
		anchors.fill: parent
		anchors.margins: -1
		z: -1
		radius: width / 2
		color: "#80000000"
	}
}
