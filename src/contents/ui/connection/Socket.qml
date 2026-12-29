import QtQuick
import QtWebSockets

/** In a file of its own, since QtWebSockets is a package that a system can lack. */
WebSocket {
	id: socket

	property string accessToken

	signal received(var message)
	signal lost()

	function open(address: string): void {
		url = address.replace(/^http/, "ws") + "/api/websocket"
		active = true
	}

	function close(): void {
		active = false
	}

	function send(message: var): void {
		sendTextMessage(JSON.stringify(message))
	}

	function sendBytes(bytes: var): void {
		sendBinaryMessage(bytes)
	}

	onTextMessageReceived: message => received(JSON.parse(message))
	onStatusChanged: status => {
		if (active && (status === WebSocket.Closed || status === WebSocket.Error))
			lost()
	}
}
