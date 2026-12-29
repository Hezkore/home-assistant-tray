import org.kde.kirigami as Kirigami
import "connection"

/** Says why an address or a login did not work. */
Kirigami.InlineMessage {
	property int problem: AddressCheck.Problem.None
	property string address

	readonly property var texts: ({
		[AddressCheck.Problem.NoServer]: i18n("No Home Assistant answers at %1.", address),
		[AddressCheck.Problem.UntrustedCertificate]: i18n("This computer does not trust the certificate of %1. Try the address your home uses on its own network, such as http://homeassistant.local:8123.", address),
		[AddressCheck.Problem.NoLogin]: i18n("The login did not finish."),
		[AddressCheck.Problem.NoPython]: i18n("Install Python 3 to connect."),
	})

	type: Kirigami.MessageType.Error
	visible: problem !== AddressCheck.Problem.None
	text: texts[problem] ?? ""
}
