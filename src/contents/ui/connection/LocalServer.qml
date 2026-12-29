import QtQuick

/** A Helper whose script also answers on a port of this computer while it runs. The port is its first argument, and it answers only a path that starts with the secret. */
Helper {
	id: server

	property int port: 0
	property var untilAnswered: null

	function serve(...texts): void {
		const firstPrivatePort = 49152
		const lastPort = 65535

		port = firstPrivatePort + Math.floor(Math.random() * (lastPort - firstPrivatePort + 1))
		secret = Array.from({length: 4}, () => Math.random().toString(36).slice(2)).join("")
		start(String(port), ...texts)
	}

	function end(): void {
		port = 0
		startTimer.stop()
		stop()
	}

	/** Asks again until the script has started. */
	function ask(path: string, answerType: string, done: var): void {
		const request = new XMLHttpRequest()
		const thisPort = port

		request.onreadystatechange = () => {
			if (request.readyState !== XMLHttpRequest.DONE || !port || thisPort !== port)
				return
			if (request.status === 200) {
				done(request.response)
			} else {
				untilAnswered = () => ask(path, answerType, done)
				startTimer.start()
			}
		}
		request.open("GET", `http://127.0.0.1:${port}/${secret}/${path}`)
		request.responseType = answerType
		request.send()
	}

	onAnswered: end()
	onFailed: end()

	readonly property Timer startTimer: Timer {
		interval: 50
		onTriggered: server.untilAnswered()
	}
}
