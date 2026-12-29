import org.kde.plasma.components as PlasmaComponents

/** A button on top of a picture. */
PictureLabel {
	id: label

	required property string iconName
	required property string text

	signal clicked()

	PlasmaComponents.ToolButton {
		display: PlasmaComponents.AbstractButton.IconOnly
		icon.name: label.iconName
		text: label.text
		onClicked: label.clicked()

		PlasmaComponents.ToolTip {
			text: label.text
		}
	}
}
