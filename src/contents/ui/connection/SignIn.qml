import QtQuick

/** Takes a person from the Connect button to a login: choose a server, then log in to it in the browser. */
Item {
	id: signIn

	enum Step { Idle, Choosing, Checking, InBrowser }

	property int step: SignIn.Step.Idle
	property int problem: AddressCheck.Problem.None
	property string address
	readonly property alias servers: discovery.servers
	readonly property alias isSearching: discovery.isSearching

	signal signedIn(string address, var login)

	function choose(): void {
		cancel()
		discovery.clear()
		step = SignIn.Step.Choosing
		search()
	}

	function search(): void {
		discovery.start()
	}

	/** Takes an address as a person types it, such as one without http. */
	function use(typedAddress: string): void {
		address = typedAddress
		problem = AddressCheck.Problem.None
		step = SignIn.Step.Checking
		checker.start(typedAddress)
	}

	function cancel(): void {
		discovery.stop()
		checker.stop()
		browser.end()
		problem = AddressCheck.Problem.None
		step = SignIn.Step.Idle
	}

	function openBrowser(): void {
		browser.serve(address, i18n("You are logged in and can close this tab."))
		openLoginPage()
	}

	/** Opened from here and not by the script, so the desktop lets the browser come to the front. */
	function openLoginPage(): void {
		browser.ask("login-page", "text", page => Qt.openUrlExternally(page))
	}

	function chooseAgain(reason: int): void {
		problem = reason
		step = SignIn.Step.Choosing
	}

	Discovery {
		id: discovery
		onPythonMissing: signIn.problem = AddressCheck.Problem.NoPython
	}

	AddressCheck {
		id: checker
		onFound: address => {
			signIn.address = address
			signIn.step = SignIn.Step.InBrowser
			signIn.openBrowser()
		}
		onNotFound: problem => signIn.chooseAgain(problem)
	}

	LocalServer {
		id: browser
		script: "sign_in.py"
		onAnswered: login => {
			signIn.cancel()
			signIn.signedIn(signIn.address, login)
		}
		onFailed: signIn.chooseAgain(AddressCheck.Problem.NoLogin)
	}
}
