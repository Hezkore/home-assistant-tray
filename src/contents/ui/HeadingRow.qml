import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

/** A name above the things that belong to it. With an icon, a click opens or closes them, or goes back. */
PlasmaComponents.ItemDelegate {
	id: row

	property string name
	property string detail
	property string leadingIcon
	property string trailingIcon
	property alias trailing: content.data
	readonly property bool canClick: leadingIcon !== "" || trailingIcon !== ""

	highlighted: activeFocus
	hoverEnabled: canClick
	down: canClick && pressed

	contentItem: RowLayout {
		id: content
		spacing: Kirigami.Units.largeSpacing

		Kirigami.Icon {
			Layout.preferredWidth: Kirigami.Units.iconSizes.small
			Layout.preferredHeight: Kirigami.Units.iconSizes.small
			visible: row.leadingIcon !== ""
			source: row.leadingIcon
		}

		PlasmaComponents.Label {
			Layout.fillWidth: true
			text: row.name
			textFormat: Text.PlainText
			elide: Text.ElideRight
			font.weight: Font.DemiBold
		}

		PlasmaComponents.Label {
			visible: text !== ""
			text: row.detail
			textFormat: Text.PlainText
			opacity: 0.6
		}

		Kirigami.Icon {
			Layout.preferredWidth: Kirigami.Units.iconSizes.small
			Layout.preferredHeight: Kirigami.Units.iconSizes.small
			visible: row.trailingIcon !== ""
			source: row.trailingIcon
		}
	}
}
