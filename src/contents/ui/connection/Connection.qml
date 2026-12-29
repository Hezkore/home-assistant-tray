import QtQuick
import org.kde.plasma.plasmoid

/** Keeps one live connection to the person's home, and never sends the login to a stranger's device. */
Item {
	id: connection

	enum Status { SignedOut, WalletLocked, LoginNeeded, Connecting, Connected, Unreachable, OtherDevice }

	property int status: Connection.Status.SignedOut
	readonly property bool isQtWebSocketsMissing: socketLoader.status === Loader.Error
	readonly property var settings: Plasmoid.configuration
	readonly property int longestRetrySeconds: 60
	property int answerSeconds: 8
	property int pingSeconds: 30

	/** Where the login may go: where the person logged in, and the address that their home gave for itself. */
	readonly property var trustedDevices: [...settings.devices, settings.externalAddress]
	readonly property var completeAddress: /^https?:\/\/[^\/]+$/

	property var login: null
	property bool isLoginNew: false
	property var untriedAddresses: []
	property string currentAddress
	property bool hasMetOtherDevice: false
	property var tokenRequest: null
	property int attempt: 0
	property int failures: 0
	property bool wasTokenRefused: false

	property int lastRequest: 0
	property var waitingRequests: ({})
	property var subscriptions: ({})
	property bool isPingUnanswered: false

	/** What the home measures in, such as °C. */
	property string temperatureUnit

	signal homeForgotten()

	function signIn(address: string, newLogin: var): void {
		stop()
		login = null
		if (address !== settings.address)
			forgetHome()
		settings.externalAddress = ""
		settings.address = address
		settings.homeName = settings.homeName || address.split("://")[1]
		settings.isLoginStored = false
		login = newLogin
		wasTokenRefused = false
		wallet.write(JSON.stringify(newLogin), isWritten => settings.isLoginStored = isWritten)
		connectHome(true)
	}

	function signOut(): void {
		if (login) {
			signOutCheck.token = login.token
			signOutCheck.devices = trustedDevices
			signOutCheck.check(currentAddress || settings.address)
		}
		stop()
		login = null
		removeLogin()
		forgetHome()
		status = Connection.Status.SignedOut
	}

	function removeLogin(): void {
		wallet.remove(() => settings.isLoginStored = false)
	}

	function forgetHome(): void {
		settings.address = ""
		settings.homeName = ""
		settings.externalAddress = ""
		settings.devices = []
		settings.openRooms = []
		homeForgotten()
	}

	function readLogin(): void {
		status = Connection.Status.WalletLocked
		wallet.read(text => {
			if (status !== Connection.Status.WalletLocked)
				return
			if (!text) {
				status = Connection.Status.LoginNeeded
				return
			}
			login = JSON.parse(text)
			connectHome()
		})
	}

	/** Only the first try after a login may trust a new device, since the network can change after it. */
	function connectHome(isAfterLogin = false): void {
		if (!login || isQtWebSocketsMissing)
			return
		isLoginNew = isAfterLogin
		failures = 0
		status = Connection.Status.Connecting
		tryAddresses()
	}

	function tryAddresses(): void {
		hasMetOtherDevice = false
		untriedAddresses = [settings.address]
		if (settings.externalAddress)
			untriedAddresses.push(settings.externalAddress)
		tryNextAddress()
	}

	function stop(): void {
		attempt++
		retry.stop()
		deadline.stop()
		addressCheck.stop()
		deviceCheck.stop()
		tokenRequest?.abort()
		tokenRequest = null
		socketLoader.item?.close()
		waitingRequests = {}
		subscriptions = {}
		isPingUnanswered = false
	}

	function tryNextAddress(): void {
		stop()
		if (untriedAddresses.length === 0) {
			retryLater()
			return
		}
		currentAddress = untriedAddresses.shift()
		deadline.start()
		if (completeAddress.test(currentAddress))
			deviceCheck.check(currentAddress)
		else
			addressCheck.start(currentAddress)
	}

	function useDevice(device: string): void {
		if (isLoginNew && !settings.devices.includes(device))
			settings.devices = [...settings.devices, device]
		isLoginNew = false
		if (!trustedDevices.includes(device)) {
			hasMetOtherDevice = true
			tryNextAddress()
			return
		}
		tokenRequest = post(currentAddress + "/auth/token",
			{grant_type: "refresh_token", refresh_token: login.token, client_id: login.client}, useTokenAnswer)
	}

	function useTokenAnswer(httpStatus: int, text: string): void {
		let answer = null

		try {
			answer = JSON.parse(text)
		} catch (error) {
			console.info(currentAddress, "gave no login answer", httpStatus)
		}

		if (httpStatus === 200 && answer?.access_token) {
			socketLoader.item.accessToken = answer.access_token
			socketLoader.item.open(currentAddress)
		} else if (answer?.error === "invalid_grant" || answer?.error === "access_denied") {
			refuseLogin()
		} else {
			tryNextAddress()
		}
	}

	function refuseLogin(): void {
		stop()
		status = Connection.Status.LoginNeeded
	}

	function retryLater(): void {
		stop()
		isLoginNew = false
		status = hasMetOtherDevice ? Connection.Status.OtherDevice : Connection.Status.Unreachable
		retry.interval = Math.min(2 ** failures, longestRetrySeconds) * 1000
		failures++
		retry.start()
	}

	function post(url: string, form: var, done: var): var {
		const request = new XMLHttpRequest()
		const thisAttempt = attempt

		request.onreadystatechange = () => {
			if (request.readyState === XMLHttpRequest.DONE && thisAttempt === attempt)
				done(request.status, request.responseText)
		}
		request.open("POST", url)
		request.setRequestHeader("Content-Type", "application/x-www-form-urlencoded")
		request.send(Object.entries(form).map(pair => pair.map(encodeURIComponent).join("=")).join("&"))
		return request
	}

	/** Without a connection it asks nothing, and answers never come after the connection is lost. */
	function request(message: var, done: var): void {
		if (status !== Connection.Status.Connected)
			return
		lastRequest++
		waitingRequests[lastRequest] = done
		socketLoader.item.send(Object.assign({id: lastRequest}, message))
	}

	/** Gives each event to onEvent until the connection is lost, and returns the number that ends it before. */
	function subscribe(message: var, onEvent: var, onAnswer = () => {}): int {
		request(message, onAnswer)
		subscriptions[lastRequest] = onEvent
		return lastRequest
	}

	/** Sends sound, to what its first byte names. */
	function sendBytes(bytes: var): void {
		socketLoader.item.sendBytes(bytes)
	}

	function unsubscribe(subscription: int): void {
		delete subscriptions[subscription]
		request({type: "unsubscribe_events", subscription}, () => {})
	}

	function receive(message: var): void {
		switch (message.type) {
		case "auth_required":
			socketLoader.item.send({type: "auth", access_token: socketLoader.item.accessToken})
			break
		case "auth_ok":
			welcome()
			break
		case "auth_invalid":
			if (wasTokenRefused) {
				refuseLogin()
			} else {
				wasTokenRefused = true
				tryAddresses()
			}
			break
		case "event":
			const onEvent = subscriptions[message.id]

			if (onEvent)
				onEvent(message.event)
			break
		default:
			const done = waitingRequests[message.id]

			delete waitingRequests[message.id]
			if (done)
				done(message)
		}
	}

	function welcome(): void {
		deadline.stop()
		failures = 0
		wasTokenRefused = false
		status = Connection.Status.Connected
		request({type: "get_config"}, message => {
			// Labels read a name with "<" as markup
			settings.homeName = message.result.location_name.replace(/</g, "")
			temperatureUnit = message.result.unit_system.temperature
			const externalAddress = (message.result.external_url ?? "").replace(/\/+$/, "")

			settings.externalAddress = externalAddress.startsWith("https://") && completeAddress.test(externalAddress) ? externalAddress : ""
		})
	}

	Component.onCompleted: {
		if (!settings.loginKey)
			settings.loginKey = String(Date.now())
		if (settings.isLoginStored && settings.address)
			readLogin()
		else if (settings.isLoginStored)
			removeLogin()
		else if (settings.address)
			status = Connection.Status.LoginNeeded
	}

	Wallet {
		id: wallet
		key: connection.settings.loginKey
	}

	Network {
		onReturned: connection.connectHome()
	}

	AddressCheck {
		id: addressCheck
		onFound: address => connection.settings.address = address
		onNotFound: connection.tryNextAddress()
	}

	DeviceCheck {
		id: deviceCheck
		onAnsweredBy: device => connection.useDevice(device)
		onUnanswered: connection.tryNextAddress()
	}

	DeviceCheck {
		id: signOutCheck

		property string token
		property var devices: []

		onAnsweredBy: device => {
			if (devices.includes(device))
				connection.post(address + "/auth/revoke", {token}, () => {})
		}
	}

	Loader {
		id: socketLoader
		source: "Socket.qml"
	}

	Connections {
		function onReceived(message): void {
			connection.receive(message)
		}
		function onLost(): void {
			if (connection.status === Connection.Status.Connected)
				connection.retryLater()
			else
				connection.tryNextAddress()
		}

		target: socketLoader.item
	}

	Connections {
		function onAddressChanged(): void {
			connection.connectHome()
		}
		function onIsSignOutRequestedChanged(): void {
			if (!connection.settings.isSignOutRequested)
				return
			connection.settings.isSignOutRequested = false
			connection.signOut()
		}

		target: Plasmoid.configuration
	}

	Timer {
		id: retry
		onTriggered: connection.tryAddresses()
	}

	Timer {
		id: deadline
		interval: connection.answerSeconds * 1000
		onTriggered: connection.tryNextAddress()
	}

	Timer {
		interval: connection.pingSeconds * 1000
		repeat: true
		running: connection.status === Connection.Status.Connected
		onTriggered: {
			if (connection.isPingUnanswered) {
				connection.retryLater()
				return
			}
			connection.isPingUnanswered = true
			connection.request({type: "ping"}, () => connection.isPingUnanswered = false)
		}
	}
}
