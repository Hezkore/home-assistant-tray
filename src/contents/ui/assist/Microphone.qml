import QtQuick
import "../connection"

/** Gives what the microphone of the desktop hears, in pieces of 16-bit mono sound. */
LocalServer {
	id: microphone

	readonly property int sampleRate: 16000
	property bool isOpen: false

	signal heard(var piece)

	function open(): void {
		isOpen = true
		serve(String(sampleRate))
		listen()
	}

	function close(): void {
		isOpen = false
		end()
	}

	function listen(): void {
		ask("", "arraybuffer", piece => {
			heard(piece)
			if (isOpen)
				listen()
		})
	}

	script: "listen.py"
	onFailed: close()
}
