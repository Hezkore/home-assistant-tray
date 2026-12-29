import org.kde.kirigami as Kirigami
import "devices"

/** Says which device did not do what a person asked of it. */
Kirigami.InlineMessage {
	required property Devices devices

	type: Kirigami.MessageType.Error
	visible: text !== ""
	text: devices.problem
}
