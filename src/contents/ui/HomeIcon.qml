import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

/** Draws an icon of Home Assistant in one color. */
Item {
	id: icon

	property string drawing
	property color color: Kirigami.Theme.textColor
	readonly property int drawingSize: 24

	implicitWidth: Kirigami.Units.iconSizes.smallMedium
	implicitHeight: implicitWidth

	Shape {
		anchors.fill: parent
		preferredRendererType: Shape.CurveRenderer

		ShapePath {
			strokeWidth: -1
			fillColor: icon.color
			fillRule: ShapePath.WindingFill
			scale: Qt.size(icon.width / icon.drawingSize, icon.height / icon.drawingSize)

			PathSvg {
				path: icon.drawing
			}
		}
	}
}
