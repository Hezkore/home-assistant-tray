import QtQuick
import QtQuick.Shapes
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

/** All colors in a circle, white in its middle. A lamp that shines white has no mark. */
T.Control {
	id: wheel

	/** From 0 to 360, clockwise from the right. Nothing while no color is chosen. */
	required property var hue

	/** From 0 in the middle to 100 at the edge. */
	required property var saturation
	required property color chosenColor
	readonly property real radius: Math.min(width, height) / 2
	readonly property int keyStep: 5

	signal chosen(real hue, real saturation)

	function chooseAt(x: real, y: real): void {
		const right = x - width / 2
		const down = y - height / 2
		const angle = Math.atan2(down, right) * 180 / Math.PI

		chosen(Math.round(angle + 360) % 360, Math.round(Math.min(Math.hypot(right, down) / radius, 1) * 100))
	}

	function move(hueStep: int, saturationStep: int): void {
		chosen(((hue ?? 0) + hueStep + 360) % 360, Math.min(Math.max((saturation ?? 0) + saturationStep, 0), 100))
	}

	opacity: enabled ? 1 : 0.4
	Accessible.role: Accessible.Dial
	Accessible.name: i18n("Color")

	Keys.onLeftPressed: move(-keyStep, 0)
	Keys.onRightPressed: move(keyStep, 0)
	Keys.onUpPressed: move(0, keyStep)
	Keys.onDownPressed: move(0, -keyStep)

	component Disk: ShapePath {
		strokeWidth: -1

		PathAngleArc {
			centerX: wheel.width / 2
			centerY: wheel.height / 2
			radiusX: wheel.radius
			radiusY: wheel.radius
			sweepAngle: 360
		}
	}

	Shape {
		anchors.fill: parent
		preferredRendererType: Shape.CurveRenderer

		Disk {
			fillGradient: ConicalGradient {
				centerX: wheel.width / 2
				centerY: wheel.height / 2
				GradientStop { position: 0; color: "#f00" }
				GradientStop { position: 1 / 6; color: "#f0f" }
				GradientStop { position: 2 / 6; color: "#00f" }
				GradientStop { position: 3 / 6; color: "#0ff" }
				GradientStop { position: 4 / 6; color: "#0f0" }
				GradientStop { position: 5 / 6; color: "#ff0" }
				GradientStop { position: 1; color: "#f00" }
			}
		}

		Disk {
			fillGradient: RadialGradient {
				centerX: wheel.width / 2
				centerY: wheel.height / 2
				centerRadius: wheel.radius
				focalX: centerX
				focalY: centerY
				GradientStop { position: 0; color: "#ffffffff" }
				GradientStop { position: 1; color: "#00ffffff" }
			}
		}
	}

	Rectangle {
		anchors.centerIn: parent
		width: wheel.radius * 2 + 4
		height: width
		radius: width / 2
		visible: wheel.visualFocus
		color: "transparent"
		border.color: Kirigami.Theme.focusColor
		border.width: 2
	}

	MouseArea {
		anchors.centerIn: parent
		width: wheel.radius * 2
		height: width
		preventStealing: true
		cursorShape: Qt.PointingHandCursor
		onPressed: mouse => {
			wheel.forceActiveFocus(Qt.MouseFocusReason)
			choose(mouse)
		}
		onPositionChanged: mouse => choose(mouse)

		function choose(mouse: MouseEvent): void {
			const point = mapToItem(wheel, mouse.x, mouse.y)

			wheel.chooseAt(point.x, point.y)
		}
	}

	ColorDot {
		readonly property real angle: (wheel.hue ?? 0) * Math.PI / 180
		readonly property real distance: (wheel.saturation ?? 0) / 100 * wheel.radius

		x: (wheel.width - width) / 2 + Math.cos(angle) * distance
		y: (wheel.height - height) / 2 + Math.sin(angle) * distance
		width: Kirigami.Units.iconSizes.smallMedium
		visible: wheel.hue !== null
		color: wheel.chosenColor
	}
}
