import QtQuick

/** Tells who answers at an address: the address itself when https proves it, or the device behind plain http. */
Helper {
	id: check

	property string address

	signal answeredBy(string device)
	signal unanswered()

	function check(newAddress: string): void {
		stop()
		address = newAddress
		if (address.startsWith("https://"))
			answeredBy(address)
		else
			start(address)
	}

	script: "find_device.py"
	onAnswered: answer => {
		if (answer.device)
			answeredBy(answer.device)
		else
			unanswered()
	}
	onFailed: unanswered()
}
