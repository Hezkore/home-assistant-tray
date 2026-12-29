import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import "devices"

/** The slider and the buttons of a device, on its card, in the tree and on its page. */
ColumnLayout {
	id: controls

	required property Devices devices
	required property string deviceId
	required property var look
	property Flickable list: null

	/** Where the Tab key goes from here. */
	property Item nextItem: null
	readonly property Item itemAfterSlider: buttons.itemAt(0) ?? nextItem
	readonly property Item firstItem: slider.item ?? buttons.itemAt(0)
	property alias slider: slider.item

	visible: look.slider !== null || look.buttons.length > 0
	spacing: Kirigami.Units.smallSpacing

	RowLayout {
		visible: controls.look.slider !== null
		spacing: Kirigami.Units.smallSpacing

		Loader {
			id: slider
			Layout.fillWidth: true
			active: controls.look.slider !== null

			sourceComponent: LevelSlider {
				list: controls.list
				steps: controls.look.slider?.steps ?? 1
				level: controls.look.slider?.level ?? 0
				enabled: controls.look.isAvailable
				focusPolicy: Qt.TabFocus
				KeyNavigation.tab: colorButton.visible ? colorButton : controls.itemAfterSlider
				Accessible.name: controls.look.name
				onChosen: level => controls.devices.setLevel(controls.deviceId, level)
			}
		}

		PlasmaComponents.Label {
			Layout.minimumWidth: Kirigami.Units.gridUnit * 2.5
			visible: text !== ""
			horizontalAlignment: Text.AlignRight
			text: controls.look.levelText
			textFormat: Text.PlainText
			opacity: 0.6
			font.features: ({tnum: 1})
		}

		ColorButton {
			id: colorButton
			visible: controls.look.color !== null && !controls.devices.isDeviceOpen
			devices: controls.devices
			deviceId: controls.deviceId
			look: controls.look
			KeyNavigation.tab: controls.itemAfterSlider
		}
	}

	Flow {
		Layout.fillWidth: true
		visible: buttons.count > 0

		Repeater {
			id: buttons
			// The buttons stay while the device changes, so a click never misses
			model: controls.look.buttons.length

			delegate: PlasmaComponents.ToolButton {
				id: button

				required property int index
				readonly property var control: controls.look.buttons[index] ?? null

				text: control ? controls.devices.wordOf(control) : ""
				enabled: control !== null && !control.isDisabled && controls.look.isAvailable
				down: control?.isChosen ? true : undefined
				focusPolicy: Qt.TabFocus
				KeyNavigation.tab: buttons.itemAt(index + 1) ?? controls.nextItem
				onClicked: controls.devices.press(controls.deviceId, control)

				contentItem: Item {
					implicitWidth: icon.implicitWidth
					implicitHeight: icon.implicitHeight

					HomeIcon {
						id: icon
						anchors.centerIn: parent
						drawing: button.control ? controls.devices.icons.drawingOf(button.control.icon) : ""
						color: button.control?.isChosen === true ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
						opacity: button.enabled ? 1 : 0.4
					}
				}

				PlasmaComponents.ToolTip {
					text: button.text
				}
			}
		}
	}
}
