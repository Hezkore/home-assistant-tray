import QtQuick
import org.kde.plasma.workspace.dbus as DBus

/** Lists the Home Assistant servers on the local network, by their announcements and by looking for them. */
Item {
	id: discovery

	readonly property alias servers: serverList
	property bool isSearching: false
	property bool isBrowsing: false

	readonly property string avahi: "org.freedesktop.Avahi"
	readonly property int anyInterface: -1
	readonly property int anyProtocol: -1
	readonly property int ipv4: 0

	signal pythonMissing()

	function start(): void {
		stop()
		isSearching = true
		finder.start()
		browse()
	}

	function stop(): void {
		isSearching = false
		isBrowsing = false
		finder.stop()
		if (browser.path)
			free(browser.path)
		browser.path = ""
	}

	function clear(): void {
		stop()
		serverList.clear()
	}

	function add(address: string, name: string): void {
		for (let row = 0; row < serverList.count; row++) {
			if (serverList.get(row).address !== address)
				continue
			if (name)
				serverList.setProperty(row, "name", name)
			return
		}
		serverList.append({address, name})
	}

	function callAvahi(path: string, iface: string, member: string, values: var, signature: string, done: var): void {
		DBus.SystemBus.asyncCall(
			{service: avahi, path, iface: avahi + "." + iface, member, arguments: values, signature},
			reply => done(reply.values),
			reply => console.info("Avahi did not answer", member, reply.error.message))
	}

	function free(path: string): void {
		callAvahi(path, "ServiceBrowser", "Free", [], "", () => {})
	}

	function browse(): void {
		const values = [new DBus.int32(anyInterface), new DBus.int32(anyProtocol), "_home-assistant._tcp", "", new DBus.uint32(0)]

		isBrowsing = true
		callAvahi("/", "Server2", "ServiceBrowserPrepare", values, "(iissu)", ([path]) => {
			if (!isBrowsing || browser.path) {
				free(String(path))
				return
			}
			browser.path = String(path)
			callAvahi(browser.path, "ServiceBrowser", "Start", [], "", () => {})
		})
	}

	ListModel {
		id: serverList
	}

	Helper {
		id: finder
		script: "find_servers.py"
		onAnswered: answer => {
			for (const address of answer.addresses)
				discovery.add(address.split("://")[1], "")
			discovery.isSearching = false
		}
		onFailed: isPythonMissing => {
			discovery.isSearching = false
			if (isPythonMissing)
				discovery.pythonMissing()
		}
	}

	DBus.SignalWatcher {
		id: browser

		function dbusItemNew(networkInterface, protocol, name, type, domain, flags): void {
			const values = [networkInterface, protocol, name, type, domain, new DBus.int32(discovery.ipv4), new DBus.uint32(0)]

			discovery.callAvahi("/", "Server", "ResolveService", values, "(iisssiu)", answer => {
				const [address, port] = answer.slice(7, 9)

				if (discovery.isBrowsing)
					discovery.add(address + ":" + port, String(name))
			})
		}
		function dbusItemRemove(): void {}
		function dbusAllForNow(): void {}
		function dbusCacheExhausted(): void {}
		function dbusFailure(message): void {
			console.info("Avahi stopped looking", message)
		}

		busType: DBus.BusType.System
		service: discovery.avahi
		iface: discovery.avahi + ".ServiceBrowser"
	}
}
