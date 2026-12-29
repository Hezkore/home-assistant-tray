import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.dbus as DBus

/** Keeps one text in KWallet. A person who refuses to open the wallet leaves the call without an answer. */
Item {
	id: wallet

	required property string key

	readonly property string service: "org.kde.kwalletd6"
	readonly property string path: "/modules/kwalletd6"
	readonly property string iface: "org.kde.KWallet"
	readonly property string application: Plasmoid.metaData.name
	readonly property string firstWallet: "kdewallet"

	/** Only the newest job counts, so a login that was signed out is never written afterwards. */
	property var nextJob: null
	property var currentJob: null
	property bool isWalletNew: false
	property var ownTransactions: ({})
	property var handles: ({})

	function read(done: var): void {
		plan({
			start: handle => call("readPassword", [handle, application, key, application], "(isss)", text => finish(() => done(text))),
			fail: () => done(""),
		})
	}

	function write(text: string, done: var): void {
		plan({
			start: handle => call("createFolder", [handle, application, application], "(iss)", () =>
				call("writePassword", [handle, application, key, text, application], "(issss)", result => finish(() => done(result === 0)))),
			fail: () => done(false),
		})
	}

	function remove(done: var): void {
		plan({
			start: handle => call("removeEntry", [handle, application, key, application], "(isss)", () => finish(done)),
			fail: () => {},
		})
	}

	function plan(job: var): void {
		nextJob = job
		if (!currentJob)
			askForHandle()
	}

	function finish(tell: var): void {
		currentJob = null
		tell()
		if (nextJob)
			askForHandle()
	}

	/** Ends the job that needed the wallet, such as when the person has turned KWallet off. */
	function giveUp(): void {
		const job = currentJob ?? nextJob

		if (!currentJob)
			nextJob = null
		if (job)
			finish(job.fail)
	}

	function plain(value: var): var {
		return value?.value ?? value
	}

	function call(member: string, values: var, signature: string, done: var, failed = giveUp): void {
		DBus.SessionBus.asyncCall(
			{service, path, iface, member, arguments: values, signature},
			reply => done(plain(reply.value)),
			reply => {
				console.info("KWallet did not answer", member, reply.error.message)
				failed()
			})
	}

	function askForHandle(): void {
		const openWallet = name => call("openAsync", [name, new DBus.int64(0), application, true], "(sxsb)", transaction => {
			ownTransactions[transaction] = true
			useHandle(transaction)
		})

		call("isEnabled", [], "", isEnabled => {
			if (isEnabled)
				call("networkWallet", [], "", openWallet, () => openWallet(firstWallet))
			else
				giveUp()
		})
	}

	/** Runs when a handle arrives and when a transaction gets its number, since either can come first. */
	function useHandle(transaction: int): void {
		if (!(transaction in ownTransactions) || !(transaction in handles))
			return

		const handle = new DBus.int32(handles[transaction])

		ownTransactions = {}
		handles = {}
		if (!nextJob)
			return
		currentJob = nextJob
		nextJob = null
		currentJob.start(handle)
	}

	DBus.SignalWatcher {
		function dbuswalletAsyncOpened(transaction, handle): void {
			const id = wallet.plain(transaction)
			const openedHandle = wallet.plain(handle)

			if (!wallet.nextJob || openedHandle < 0)
				return
			wallet.handles[id] = openedHandle
			wallet.useHandle(id)
		}
		function dbuswalletCreated(): void {
			wallet.isWalletNew = true
		}
		/** A wallet that was just created opens without giving a handle. */
		function dbuswalletOpened(): void {
			if (wallet.isWalletNew && wallet.nextJob)
				wallet.askForHandle()
			wallet.isWalletNew = false
		}
		function dbuswalletDeleted(): void {}
		function dbuswalletClosed(): void {}
		function dbuswalletClosedId(): void {}
		function dbusallWalletsClosed(): void {}
		function dbuswalletListDirty(): void {}
		function dbusfolderListUpdated(): void {}
		function dbusfolderUpdated(): void {}
		function dbusapplicationDisconnected(): void {}

		busType: DBus.BusType.Session
		service: wallet.service
		path: wallet.path
		iface: wallet.iface
	}
}
