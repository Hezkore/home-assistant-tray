/** Makes the rooms, their rows and the texts on them from what Home Assistant tells. */

import {domainOf, switchDomains} from "./controls.mjs"
import {allTabs, tabsOf} from "./tabs.mjs"

/** Home Assistant leaves out most of these in its rooms too. The rest, such as a scene, has no state worth reading. */
export const unseenDomains = [
	"ai_task", "assist_satellite", "automation", "button", "configurator", "conversation", "device_tracker",
	"geo_location", "image", "input_button", "notify", "persistent_notification", "person", "scene", "script", "stt", "sun",
	"tag", "todo", "tts", "update", "wake_word", "zone",
]

/** No area of a home can have this ID, since they have no hyphen. */
const otherRoom = "other-room"
const unseenPlatformsWithoutRoom = new Set(["automation", "script", "hassio", "backup", "mobile_app", "zone", "person"])
const numberDomains = new Set(["counter", "input_number", "number"])

const domainOrder = [
	"light", "climate", "humidifier", "water_heater", "fan", "camera", "alarm_control_panel", "lock", "cover", "media_player",
	"vacuum", "lawn_mower", "valve", "switch", "input_boolean", "siren",
]
const lastDomains = ["binary_sensor", "sensor"]

function rankOf(domain) {
	const rank = domainOrder.indexOf(domain)
	const lastRank = lastDomains.indexOf(domain)

	if (lastRank >= 0)
		return domainOrder.length + 1 + lastRank
	return rank >= 0 ? rank : domainOrder.length
}

/** Sorts "Lamp 2" before "Lamp 10", as Home Assistant does. */
function sortTextOf(name) {
	const mostDigits = 12

	return name.replace(/\d+/g, digits => digits.padStart(mostDigits, "0"))
}

/** Finds "Kök" for "kok". */
export function plain(text) {
	return text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase()
}

/** Home Assistant answers in English for a language that it does not know, such as sv-SE. */
export function homeLanguage(languages) {
	const regionalLanguages = ["en-GB", "es-419", "pt-BR", "sr-Latn", "zh-Hans", "zh-Hant"]

	return languages.find(language => regionalLanguages.includes(language)) ?? languages[0].split("-")[0]
}

/** Puts the lists of areas, floors, devices and entities together. */
export function readRegistry(areas, floors, devices, entities) {
	const roomOfDevice = new Map(devices.map(device => [device.id, device.area_id]))
	const floorOrder = new Map(floors.map((floor, index) => [floor.floor_id, index]))
	const floorNames = new Map(floors.map(floor => [floor.floor_id, floor.name]))
	const temperatures = new Set(areas.map(area => area.temperature_entity_id))
	const climateSensors = new Set([...temperatures, ...areas.map(area => area.humidity_entity_id)])
	const entries = new Map()
	const unseen = []

	const rooms = areas.map((area, order) => ({
		id: area.area_id,
		name: area.name,
		floor: floorNames.get(area.floor_id) ?? "",
		floorOrder: floorOrder.get(area.floor_id) ?? floors.length,
		order,
		temperature: area.temperature_entity_id ?? "",
		icon: area.icon ?? "mdi:texture-box",
	}))

	for (const entity of entities) {
		const roomId = entity.ai ?? roomOfDevice.get(entity.di) ?? otherRoom
		const isTechnical = entity.hb === true || entity.ec !== undefined
		const isUnseen = isTechnical || (roomId === otherRoom && unseenPlatformsWithoutRoom.has(entity.pl))

		entries.set(entity.ei, {roomId, isUnseen, platform: entity.pl, wordKey: entity.tk ?? "", decimals: entity.dp, icon: entity.ic})
		if (isUnseen && !temperatures.has(entity.ei))
			unseen.push(entity.ei)
	}
	rooms.sort((one, other) => one.floorOrder - other.floorOrder || one.order - other.order)
	return {rooms, entries, unseen, climateSensors}
}

/** The integrations that have words and icons of their own for a state. */
export function wordPlatforms(registry) {
	return [...new Set([...registry.entries.values()].filter(entry => entry.wordKey && !entry.isUnseen).map(entry => entry.platform))]
}

/** Takes one message of the live feed, and tells whether a device came, went or got another name. */
export function applyStates(states, message) {
	let isAnotherSet = false

	for (const [id, added] of Object.entries(message.a ?? {})) {
		states.set(id, {state: added.s, attributes: added.a})
		isAnotherSet = true
	}
	for (const id of message.r ?? [])
		isAnotherSet = states.delete(id) || isAnotherSet
	for (const [id, change] of Object.entries(message.c ?? {})) {
		const old = states.get(id)
		const added = change["+"] ?? {}

		if (!old)
			continue
		const attributes = Object.assign({}, old.attributes, added.a)

		for (const name of change["-"]?.a ?? [])
			delete attributes[name]
		states.set(id, {state: added.s ?? old.state, attributes})
		if (attributes.friendly_name !== old.attributes.friendly_name || attributes.device_class !== old.attributes.device_class)
			isAnotherSet = true
	}
	return isAnotherSet
}

/** Gives each room its devices, and leaves out the rooms without any. */
export function makeRooms(registry, states, otherName) {
	const other = {id: otherRoom, name: otherName, floor: "", temperature: "", icon: "mdi:devices", devices: []}
	const rooms = [...registry.rooms.map(room => Object.assign({devices: []}, room)), other]
	const roomOfId = new Map(rooms.map(room => [room.id, room]))

	for (const [id, {attributes}] of states) {
		const entry = registry.entries.get(id)
		const domain = domainOf(id)
		const isBattery = domain === "sensor" && attributes.device_class === "battery"

		if (entry?.isUnseen || isBattery)
			continue
		const room = roomOfId.get(entry?.roomId) ?? other
		const name = attributes.friendly_name || id

		room.devices.push({
			id, name, rank: rankOf(domain), isSwitch: switchDomains.has(domain),
			tabs: registry.climateSensors.has(id) ? ["climate"] : tabsOf(domain, attributes.device_class),
			sortText: sortTextOf(name), searchText: plain(`${room.name} ${name}`),
		})
	}
	for (const room of rooms)
		room.devices.sort((one, two) => one.rank - two.rank || one.sortText.localeCompare(two.sortText) || one.id.localeCompare(two.id))
	return rooms.filter(room => room.devices.length > 0)
}

/** The row that switches all lights of a room, or of the whole home without one. No area can have this ID, since they have no hyphen. */
function lightsOf(roomId = "") {
	return `lights-${roomId}`
}

/** Finds a room, a device or the lights of a room by the ID that a row has. */
export function itemsOf(rooms, allLightsName) {
	const items = new Map()
	const allLights = []

	for (const room of rooms) {
		const lights = room.devices.filter(device => device.tabs.includes("lights")).map(device => device.id)

		allLights.push(...lights)
		items.set(room.id, {name: room.name, valueId: room.temperature, icon: room.icon, isRoom: true, isSwitch: false})
		items.set(lightsOf(room.id), {name: room.name, lights})
		for (const {id, name, isSwitch} of room.devices)
			items.set(id, {name, valueId: id, isRoom: false, isSwitch})
	}
	return items.set(lightsOf(), {name: allLightsName, lights: allLights})
}

/** The tabs that the home has a device for. */
export function shownTabs(rooms) {
	return allTabs.filter(tab => tab === "home" || rooms.some(room => room.devices.some(device => device.tabs.includes(tab))))
}

const isCamera = ({id}) => id.startsWith("camera.")

/** Lines of the list, each with up to a few items side by side. KIND is "heading", "room" or "device". Cameras are never beside others, since their pictures are high, and fill their line. */
function linesOf(kind, items, section, columns, isOpen = false) {
	const lines = []

	let start = 0

	while (start < items.length) {
		let end = start + 1

		while (end < Math.min(start + columns, items.length) && isCamera(items[end]) === isCamera(items[start]))
			end++
		lines.push({itemId: items[start].id, kind, section, columns: isCamera(items[start]) ? end - start : columns, isOpen, cardIds: items.slice(start, end).map(item => item.id).join(" ")})
		start = end
	}
	return lines
}

/**
 * Lists what to show. In the home tab, the tree has every room, and under each open one its devices.
 * The cards are the rooms, or the devices of the one that a person went into.
 * A search shows what it finds in the whole home, and each other tab shows its devices, under the names of their rooms.
 */
export function makeRows(rooms, {tab, isTree, openRooms, enteredRoom, query, roomColumns, deviceColumns, otherFloorName}) {
	const words = plain(query).split(/\s+/).filter(word => word)
	const isSearch = words.length > 0
	const isHome = !isSearch && tab === "home"
	const isLights = !isSearch && tab === "lights"
	const hasFloors = new Set(rooms.map(room => room.floor)).size > 1
	const sectionOf = room => hasFloors ? room.floor || otherFloorName : ""
	const entered = rooms.find(room => room.id === enteredRoom)
	const rows = []

	if (isHome && !isTree) {
		if (entered)
			return linesOf("device", entered.devices, "", deviceColumns)
		for (const section of new Set(rooms.map(sectionOf)))
			rows.push(...linesOf("room", rooms.filter(room => sectionOf(room) === section), section, roomColumns))
		return rows
	}
	if (isLights)
		rows.push(...linesOf("heading", [{id: lightsOf()}], "", 1))
	for (const room of rooms) {
		const isOpen = !isHome || openRooms.has(room.id)
		const isShown = device => isSearch ? words.every(word => device.searchText.includes(word)) : isHome || device.tabs.includes(tab)
		const devices = isOpen ? room.devices.filter(isShown) : []

		if (!isHome && devices.length === 0)
			continue
		rows.push(...linesOf("heading", [isLights ? {id: lightsOf(room.id)} : room], sectionOf(room), 1, isOpen))
		rows.push(...linesOf("device", devices, sectionOf(room), isTree ? 1 : deviceColumns))
	}
	return rows
}

/** Picks the icon for a state, or for a number the one of the highest step that it reaches. */
function iconForState(choices, state) {
	const steps = Object.keys(choices?.range ?? {}).map(Number).filter(step => step <= Number(state))

	return choices?.state?.[state] ?? choices?.range?.[Math.max(...steps)] ?? choices?.default
}

/** Names the icon that Home Assistant shows for a device. ICONS has those of the integrations and those of each kind of device. */
export function iconOf(id, entry, {state, attributes}, icons) {
	const domain = domainOf(id)
	const kinds = icons.common[domain]

	return entry?.icon ?? attributes.icon
		?? iconForState(icons.own[entry?.platform]?.[domain]?.[entry?.wordKey], state)
		?? iconForState(kinds?.[attributes.device_class] ?? kinds?._, state)
		?? "mdi:bookmark"
}

function spaceBefore(unit, language) {
	const languagesWithSpaceBeforePercent = ["cs", "de", "fi", "fr", "sk", "sv"]

	if (unit === "°" || (unit === "%" && !languagesWithSpaceBeforePercent.includes(language)))
		return ""
	return " "
}

export function amountText(amount, decimals, unit, tell) {
	return tell.number(amount, decimals) + (unit ? spaceBefore(unit, tell.language) + unit : "")
}

/** What a player plays, or what a thermostat measures, to go with their state. */
function detailOf(domain, state, attributes, tell) {
	const {media_title: title, media_artist: artist, media_series_title: series, app_name: app} = attributes
	const {current_temperature: temperature, current_humidity: humidity} = attributes

	if (domain === "media_player" && ["playing", "paused"].includes(state))
		return [title, artist ?? series ?? app].filter(text => text).join(" - ")
	if (typeof temperature === "number")
		return tell.now(amountText(temperature, temperature % 1 === 0 ? 0 : 1, tell.temperatureUnit, tell))
	return typeof humidity === "number" ? tell.now(amountText(humidity, 0, "%", tell)) : ""
}

/** Says a state as Home Assistant says it. TELL has the words, the language and the formats of the desktop. */
export function valueText(id, entry, {state, attributes}, tell) {
	const domain = domainOf(id)
	const kind = attributes.device_class
	const ownWords = entry?.wordKey ? `component.${entry.platform}.entity.${domain}.${entry.wordKey}` : ""
	const unit = tell.words[`${ownWords}.unit_of_measurement`] ?? attributes.unit_of_measurement
	const isNumber = unit !== undefined || attributes.state_class !== undefined || numberDomains.has(domain)

	if (state === "unavailable" || state === "unknown")
		return tell[state]
	if (isNumber && state !== "" && isFinite(state)) {
		const writtenDecimals = (state.split(".")[1] ?? "").length

		return amountText(Number(state), entry?.decimals ?? Math.min(writtenDecimals, 2), unit, tell)
	}
	if ((kind === "timestamp" || domain === "event") && !isNaN(Date.parse(state)))
		return tell.date(new Date(state))
	const word = tell.words[`${ownWords}.state.${state}`]
		?? tell.words[`component.${domain}.entity_component.${kind}.state.${state}`]
		?? tell.words[`component.${domain}.entity_component._.state.${state}`]
		?? state
	const detail = detailOf(domain, state, attributes, tell)

	if (domain === "media_player")
		return detail || word
	return detail ? `${word}, ${detail}` : word
}
