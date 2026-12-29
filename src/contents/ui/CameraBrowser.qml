import QtQuick
import QtWebChannel
import QtWebEngine
import "connection"

/** The live video of a camera that sends it only to a web browser (WebRTC), such as one from Nest. In a file of its own, since QtWebEngine is a package that a system can lack. */
WebEngineView {
	id: browser

	required property Connection connection
	required property string deviceId
	property bool isMuted: true
	property bool isPlaying: false
	property bool hasSound: false
	property size videoSize
	property int subscription: 0
	property string session: ""

	/** The ways to reach this computer that the page found before the camera's session began. */
	property var earlyCandidates: []

	signal failed()

	function receive(event: var): void {
		switch (event.type) {
		case "session":
			session = event.session_id
			earlyCandidates.forEach(home.sendCandidate)
			break
		case "answer":
			home.answered(event.answer)
			break
		case "candidate":
			home.candidateFound(event.candidate)
			break
		case "error":
			failed()
			break
		}
	}

	// A click belongs to the popup
	enabled: false
	backgroundColor: "transparent"
	audioMuted: isMuted
	settings.playbackRequiresUserGesture: false
	url: Qt.resolvedUrl("CameraBrowser.html")

	webChannel: WebChannel {
		registeredObjects: [home]
	}

	Component.onDestruction: {
		if (subscription > 0)
			connection.unsubscribe(subscription)
	}

	/** What the page can reach, and nothing else. */
	QtObject {
		id: home

		signal configured(configuration: var, dataChannel: string)
		signal answered(sdp: string)
		signal candidateFound(candidate: var)

		function askConfiguration(): void {
			browser.connection.request({type: "camera/webrtc/get_client_config", entity_id: browser.deviceId}, ({success, result}) => {
				if (success)
					configured(result.configuration, result.dataChannel ?? "")
				else
					browser.failed()
			})
		}

		function sendOffer(offer: string): void {
			browser.subscription = browser.connection.subscribe({type: "camera/webrtc/offer", entity_id: browser.deviceId, offer}, browser.receive, ({success}) => {
				if (!success)
					browser.failed()
			})
		}

		function sendCandidate(candidate: var): void {
			if (browser.session)
				browser.connection.request({type: "camera/webrtc/candidate", entity_id: browser.deviceId, session_id: browser.session, candidate}, () => {})
			else
				browser.earlyCandidates.push(candidate)
		}

		function tellPlaying(width: real, height: real, hasSound: bool): void {
			browser.videoSize = Qt.size(width, height)
			browser.hasSound = hasSound
			browser.isPlaying = true
		}

		function fail(): void {
			browser.failed()
		}

		WebChannel.id: "home"
	}
}
