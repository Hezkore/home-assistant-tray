import QtQuick
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.plasmoid
import "../connection"
import "cameras.mjs" as Cameras
import "colors.mjs" as Colors
import "controls.mjs" as Controls
import "rooms.mjs" as Rooms

/** Keeps the rooms and devices of the home as rows to show. Follows the home only while someone looks, to save power. */
Item {
	id: devices

	required property Connection connection
	required property bool isWatched
	property string query
	property string problem
	property bool isLoaded: false
	property int roomColumns: 1
	property int deviceColumns: 1
	readonly property bool isTree: Plasmoid.configuration.isTree

	/** The tabs of this home, and the one that shows. */
	property var tabs: ["home"]
	property string tab: "home"
	readonly property bool isHome: tab === "home" && query.trim() === ""

	/** The room whose cards show in place of the rooms. */
	property string enteredRoom
	readonly property bool isInRoom: isHome && !isTree && items.has(enteredRoom)

	/** The device whose own page shows in place of everything else. */
	property string openedDevice
	readonly property bool isDeviceOpen: items.has(openedDevice)
	property string fullScreenCamera
	readonly property bool canGoBack: isDeviceOpen || query !== "" || isInRoom || tab !== "home"

	/** Grows with each change of the home or of a wish, so whoever shows a device looks again. */
	property int revision: 0
	readonly property alias rows: rowModel
	readonly property alias icons: iconDrawings
	readonly property bool isConnected: connection.status === Connection.Status.Connected
	readonly property var locale: Qt.locale()
	readonly property string language: Rooms.homeLanguage(locale.uiLanguages)

	property int loads: 0
	property var registry: null
	property var words: ({})
	property var iconNames: ({common: {}, own: {}})
	property var states: new Map()
	property var rooms: []
	property var items: new Map()
	readonly property bool hasTemperatures: rooms.some(room => room.temperature)
	property var shownRows: []

	readonly property var tell: ({
		language, words, temperatureUnit: connection.temperatureUnit, unavailable: i18n("Unavailable"), unknown: i18n("Unknown"),
		number: (value, decimals) => value.toLocaleString(locale, "f", decimals),
		now: amount => i18nc("@info What a thermostat measures, after its state, such as Heat, now 21 °C", "now %1", amount),
		date: date => KCoreAddons.Format.formatRelativeDateTime(date, Locale.ShortFormat),
	})

	/** What a person asked of a device, until the home tells that it happened, as controls.mjs makes it. */
	property var wishes: new Map()

	/** The devices that the home has an order for and has not answered yet. */
	property var askedDevices: new Set()

	property int feed: 0
	property bool isFeedNew: false

	function load(): void {
		const thisLoad = ++loads
		const list = name => ({type: `config/${name}_registry/list`})
		const ask = message => new Promise(done => connection.request(message, answer => done(answer.success ? answer.result : null)))
		const askAll = (messages, done) => Promise.all(messages.map(ask)).then(answers => {
			if (thisLoad === loads)
				done(answers)
		})

		askAll([list("area"), list("floor"), list("device"), {type: "config/entity_registry/list_for_display"}], answers => {
			const [areas, floors, homeDevices, entities] = answers
			const newRegistry = Rooms.readRegistry(areas ?? [], floors ?? [], homeDevices ?? [], entities?.entities ?? [])
			const own = {category: "entity", integration: Rooms.wordPlatforms(newRegistry)}
			const common = {category: "entity_component"}
			const buttons = {category: "services", integration: Controls.buttonDomains}
			const requests = [common, own, buttons].map(part => Object.assign({type: "frontend/get_translations", language}, part))
				.concat([common, own].map(part => Object.assign({type: "frontend/get_icons"}, part)))

			askAll(requests, ([commonWords, ownWords, buttonWords, commonIcons, ownIcons]) => {
				registry = newRegistry
				words = Object.assign({}, commonWords?.resources, ownWords?.resources, buttonWords?.resources)
				iconNames = {common: commonIcons?.resources ?? {}, own: ownIcons?.resources ?? {}}
				watch()
			})
		})
	}

	function watch(): void {
		stopWatching()
		isFeedNew = true
		feed = connection.subscribe(
			{type: "subscribe_entities", exclude: {domains: Rooms.unseenDomains, entities: registry.unseen}}, receive)
	}

	function stopWatching(): void {
		if (feed)
			connection.unsubscribe(feed)
		feed = 0
	}

	function receive(message: var): void {
		if (isFeedNew) {
			states = new Map()
			isFeedNew = false
		}
		if (Rooms.applyStates(states, message)) {
			rooms = Rooms.makeRooms(registry, states, i18nc("@title The devices without a room", "Other"))
			items = Rooms.itemsOf(rooms, i18n("All lights"))
			// So that a page never opens again by itself when its device or room comes back
			if (!items.has(openedDevice))
				openedDevice = ""
			if (!items.has(enteredRoom))
				enteredRoom = ""
			showTabs(Rooms.shownTabs(rooms))
			// Before anyone looks, so the rooms never show without their icons
			for (const room of rooms)
				icons.drawingOf(room.icon)
			showRows()
			isLoaded = true
		} else {
			for (const id of Object.keys(message.c ?? {})) {
				const wish = wishes.get(id)

				if (wish?.isAsked && Controls.isWishTrue(id, wish, states.get(id)))
					wishes.delete(id)
			}
		}
		revision++
		if (!isWatched)
			stopWatching()
	}

	function toggleRoom(id: string): void {
		const openRooms = Plasmoid.configuration.openRooms

		Plasmoid.configuration.openRooms = openRooms.includes(id) ? openRooms.filter(room => room !== id) : [...openRooms, id]
		showRows()
	}

	function showTabs(newTabs: var): void {
		// The tabs on the screen are made again with each new list
		if (newTabs.join() !== tabs.join())
			tabs = newTabs
		if (!tabs.includes(tab))
			tab = "home"
	}

	/** Leaves the device, ends the search, leaves the room, or leaves the tab, one at a time. */
	function goBack(): void {
		if (isDeviceOpen)
			openedDevice = ""
		else if (query)
			query = ""
		else if (isInRoom)
			enteredRoom = ""
		else
			goHome()
	}

	function showFullScreen(camera: string): void {
		openedDevice = ""
		fullScreenCamera = camera
	}

	/** Goes back to what a person sees first. */
	function goHome(): void {
		openedDevice = ""
		query = ""
		enteredRoom = ""
		tab = "home"
	}

	/** Switches a device, or all lights of a room. */
	function turn(itemId: string, isOn: bool): void {
		const lights = items.get(itemId)?.lights?.filter(id => isAvailable(id) && isOnNow(id) !== isOn)

		if (!lights)
			want([itemId], Controls.wishToTurn(itemId, isOn))
		else if (lights.length > 0)
			want(lights, Controls.wishToTurn(lights[0], isOn), true)
	}

	function setLevel(id: string, level: int): void {
		want([id], Controls.wishForLevel(id, sliderOf(id), level))
	}

	function setColor(id: string, hue: real, saturation: real): void {
		want([id], Colors.wishForHue(hue, saturation))
	}

	function setWarmth(id: string, level: int): void {
		want([id], Colors.wishForWarmth(states.get(id).attributes, level))
	}

	/** Gives the addresses of the live picture of a camera, the best one first. */
	function findVideo(id: string, done: var): void {
		const state = states.get(id)
		const plainVideo = connection.currentAddress + Cameras.plainVideoPath(id, state)

		if (!Cameras.hasStream(state)) {
			done({addresses: [plainVideo], needsBrowser: false})
			return
		}
		connection.request({type: "camera/capabilities", entity_id: id}, ({success: isKnown, result: abilities}) => {
			if (isKnown && !abilities.frontend_stream_types.includes("hls")) {
				done({addresses: [], needsBrowser: true})
				return
			}
			connection.request({type: "camera/stream", entity_id: id}, ({success, result}) =>
				done({addresses: success ? [connection.currentAddress + result.url, plainVideo] : [plainVideo], needsBrowser: false}))
		})
	}

	/** Every press counts, so it never waits for the answer to the one before. */
	function press(id: string, button: var): void {
		want([id], Controls.wishToPress(id, button), true)
	}

	/** Shows the wish at once, as Home Assistant does, and what the home tells after that. */
	function want(ids: var, wish: var, isUrgent = false): void {
		problem = ""
		ids.forEach(id => wishes.set(id, wish))
		revision++
		if (isUrgent || !askedDevices.has(ids[0]))
			ask(ids, wish)
	}

	/** A device gets one order at a time and then only the newest, so a drag dims a lamp live and never floods it. */
	function ask(ids: var, wish: var): void {
		const name = ids.length > 1 ? i18n("All lights") : states.get(ids[0])?.attributes.friendly_name || ids[0]

		ids.forEach(id => askedDevices.add(id))
		wish.isAsked = true
		connection.request(Object.assign({type: "call_service", target: {entity_id: ids}}, wish.order), answer => {
			const waitingIds = ids.filter(id => wishes.has(id) && !wishes.get(id).isAsked)

			ids.forEach(id => askedDevices.delete(id))
			waitingIds.forEach(id => ask([id], wishes.get(id)))
			wish.isAnswered = true
			if (answer.success) {
				wishTimer.restart()
				return
			}
			forgetWishes(oldWish => oldWish === wish)
			if (waitingIds.length === 0) {
				// The message on the screen reads a name with "<" as markup
				problem = i18n("%1 did not change. %2", name, answer.error.message).replace(/</g, "")
			}
		})
	}

	function forgetWishes(isOver: var): void {
		// Qt skips the next entry of a map when one goes away during the loop
		for (const [id, wish] of Array.from(wishes)) {
			if (isOver(wish))
				wishes.delete(id)
		}
		revision++
	}

	function isAvailable(id: string): bool {
		return states.get(id)?.state !== "unavailable"
	}

	/** What a device does, or what a person asked it to do. */
	function stateNow(id: string): var {
		const state = states.get(id)
		const wishedState = wishes.get(id)?.states?.[0]

		return state && wishedState ? {state: wishedState, attributes: state.attributes} : state
	}

	function isOnNow(id: string): bool {
		return stateNow(id)?.state === "on"
	}

	function sliderOf(id: string): var {
		return Controls.sliderOf(id, stateNow(id), wishes.get(id), connection.temperatureUnit)
	}

	/** What to show of a room, of all its lights or of a device, at the current revision. */
	function lookOf(itemId: string, currentRevision: int): var {
		const item = items.get(itemId)

		if (item?.lights)
			return lookOfLights(item)
		const {name = "", valueId = "", icon: roomIcon = "", isRoom = false, isSwitch = false} = item ?? {}
		const state = stateNow(valueId)
		const isKnown = state !== undefined && state.state !== "unavailable" && state.state !== "unknown"
		const entry = registry?.entries.get(valueId)
		const look = {
			name, isRoom, isSwitch, isKnown, isAvailable: isAvailable(valueId), isOn: isOnNow(valueId),
			text: "", icon: roomIcon, isActive: false, slider: null, levelText: "", buttons: [], color: null, picture: "",
		}

		if (state && (isKnown || !isRoom))
			look.text = Rooms.valueText(valueId, entry, state, tell)
		if (!state || isRoom)
			return look
		look.icon = Rooms.iconOf(valueId, entry, state, iconNames)
		look.isActive = Controls.isActive(valueId, state.state)
		look.slider = sliderOf(valueId)
		look.buttons = Controls.buttonsOf(valueId, state)
		switch (Controls.domainOf(valueId)) {
		case "light":
			look.color = Colors.colorOf(state, wishes.get(valueId))
			break
		case "camera":
			if (!Cameras.hasPicture(state))
				break
			look.picture = connection.currentAddress + Cameras.picturePath(valueId, state)
			// Its picture says the rest
			if (state.state !== "recording")
				look.text = ""
		}
		if (look.slider && look.slider.value !== null) {
			const {value, decimals, unit, isState} = look.slider

			look[isState ? "text" : "levelText"] = Rooms.amountText(value, decimals, unit, tell)
		}
		return look
	}

	function lookOfLights({name, lights}): var {
		const count = lights.filter(isOnNow).length

		return {
			name, isRoom: true, isSwitch: true, isKnown: true, isAvailable: lights.some(isAvailable), isOn: count > 0,
			text: count > 0 ? i18ncp("@info How many lights of a room are on", "%1 on", "%1 on", count) : "", icon: "", isActive: count > 0, slider: null, levelText: "", buttons: [], color: null, picture: "",
		}
	}

	function wordOf(button: var): string {
		return words[button.word] ?? button.service.replace(/_/g, " ")
	}

	/** Changes only the rows that differ, so nothing else on the screen moves. */
	function showRows(): void {
		const newRows = Rooms.makeRows(rooms, {
			tab, isTree, openRooms: new Set(Plasmoid.configuration.openRooms), enteredRoom, query, roomColumns, deviceColumns, otherFloorName: i18nc("@title The rooms without a floor", "Other rooms"),
		})
		const newIds = new Set(newRows.map(row => row.itemId))
		const oldIds = new Set(shownRows.map(row => row.itemId))
		const remove = (index, count) => {
			if (count > 0)
				rowModel.remove(index, count)
			shownRows.splice(index, count)
		}

		newRows.forEach((row, index) => {
			let gone = 0

			while (index + gone < shownRows.length && !newIds.has(shownRows[index + gone].itemId))
				gone++
			remove(index, gone)
			if (shownRows[index]?.itemId === row.itemId) {
				if (Object.keys(row).some(role => row[role] !== shownRows[index][role]))
					rowModel.set(index, row)
				shownRows[index] = row
				return
			}
			if (oldIds.has(row.itemId))
				remove(index, shownRows.length - index)
			rowModel.insert(index, row)
			shownRows.splice(index, 0, row)
		})
		remove(newRows.length, shownRows.length - newRows.length)
	}

	onRoomColumnsChanged: showRows()
	onDeviceColumnsChanged: showRows()
	onIsTreeChanged: showRows()
	onEnteredRoomChanged: showRows()
	onTabChanged: showRows()
	onQueryChanged: showRows()
	onIsWatchedChanged: {
		if (isWatched && isConnected && registry) {
			watch()
		} else if (!isWatched) {
			problem = ""
			goHome()
			if (!isFeedNew)
				stopWatching()
		}
	}
	onIsConnectedChanged: {
		feed = 0
		wishes = new Map()
		askedDevices = new Set()
		if (!isConnected)
			return
		load()
		for (const name of ["area", "floor", "device", "entity"])
			connection.subscribe({type: "subscribe_events", event_type: `${name}_registry_updated`}, () => reloadTimer.restart())
	}

	Connections {
		function onHomeForgotten(): void {
			devices.isLoaded = false
			devices.registry = null
			devices.fullScreenCamera = ""
			devices.goHome()
		}

		target: devices.connection
	}

	ListModel {
		id: rowModel
	}

	IconDrawings {
		id: iconDrawings
	}

	/** Keeps a text such as "5 minutes ago" true. */
	Timer {
		interval: 60000
		repeat: true
		running: devices.isWatched
		onTriggered: devices.revision++
	}

	/** Many changes come at once, such as when a person adds a device with ten sensors. */
	Timer {
		id: reloadTimer
		interval: 500
		onTriggered: devices.load()
	}

	Timer {
		id: wishTimer
		interval: 2000
		onTriggered: devices.forgetWishes(wish => wish.isAnswered)
	}
}
