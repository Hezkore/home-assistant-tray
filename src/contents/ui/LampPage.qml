import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "devices"
import "devices/colors.mjs" as Colors

/** The brightness, the warmth and the color of one lamp. */
ColumnLayout {
	id: lampPage

	required property Devices devices
	required property string deviceId
	readonly property var look: devices.lookOf(deviceId, devices.revision)
	readonly property var lampColor: look.color

	function warmthColor(position: real): color {
		const {warmest = 2000, coldest = 6500} = lampColor ?? {}

		return Qt.rgba(...Colors.rgbOfWarmth(warmest + (coldest - warmest) * position), 1)
	}

	spacing: Kirigami.Units.largeSpacing
	Component.onCompleted: (brightness.firstItem ?? wheel).forceActiveFocus()

	DeviceControls {
		id: brightness
		Layout.fillWidth: true
		devices: lampPage.devices
		deviceId: lampPage.deviceId
		look: lampPage.look
		nextItem: warmth
	}

	LevelSlider {
		id: warmth
		Layout.fillWidth: true
		visible: lampPage.lampColor?.hasWarmth === true
		enabled: lampPage.look.isAvailable
		steps: Colors.warmthSteps
		level: lampPage.lampColor?.warmthLevel ?? steps / 2
		focusPolicy: Qt.TabFocus
		KeyNavigation.tab: wheel
		Accessible.name: i18nc("@label:slider From warm to cold white light", "Warmth")
		onChosen: level => lampPage.devices.setWarmth(lampPage.deviceId, level)

		background: Rectangle {
			x: warmth.leftPadding
			y: (warmth.height - height) / 2
			width: warmth.availableWidth
			implicitWidth: Kirigami.Units.gridUnit * 10
			height: Kirigami.Units.smallSpacing * 2
			radius: height / 2

			gradient: Gradient {
				orientation: Gradient.Horizontal
				GradientStop { position: 0; color: lampPage.warmthColor(0) }
				GradientStop { position: 0.5; color: lampPage.warmthColor(0.5) }
				GradientStop { position: 1; color: lampPage.warmthColor(1) }
			}
		}

		// A lamp that shines in a color has no warmth
		Binding {
			target: warmth.handle
			property: "opacity"
			value: lampPage.lampColor?.warmthLevel === null && !warmth.pressed ? 0 : 1
		}
	}

	ColorWheel {
		id: wheel
		Layout.fillWidth: true
		Layout.fillHeight: true
		visible: lampPage.lampColor?.hasHues === true
		enabled: lampPage.look.isAvailable
		hue: lampPage.lampColor?.hue ?? null
		saturation: lampPage.lampColor?.saturation ?? null
		chosenColor: lampPage.lampColor?.rgb ? Qt.rgba(...lampPage.lampColor.rgb, 1) : "transparent"
		KeyNavigation.tab: brightness.firstItem
		onChosen: (hue, saturation) => lampPage.devices.setColor(lampPage.deviceId, hue, saturation)
	}

	Item {
		Layout.fillHeight: true
		visible: !wheel.visible
	}
}
