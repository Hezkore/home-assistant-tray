import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

/** A dark strip that keeps what is on top of a picture readable, whatever the picture and the theme are. */
Rectangle {
	default property alias content: row.data

	Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
	Kirigami.Theme.inherit: false

	anchors.margins: Kirigami.Units.smallSpacing
	implicitWidth: row.implicitWidth
	implicitHeight: Math.max(row.implicitHeight, Kirigami.Units.gridUnit * 1.5)
	radius: Kirigami.Units.cornerRadius
	color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.85)

	RowLayout {
		id: row
		anchors.fill: parent
		spacing: Kirigami.Units.smallSpacing
	}
}
