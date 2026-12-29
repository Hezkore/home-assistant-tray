/** What a person can set on a device: its level with a slider, and the rest with buttons. */

const percent = {from: 0, to: 100, step: 1, decimals: 0, unit: "%"}
const position = {
	field: "position",
	rangeOf: ({supported_features: features}) => features & 4 ? percent : null,
	valueOf: ({attributes}) => attributes.current_position,
}
const temperature = {
	service: "set_temperature",
	field: "temperature",
	// A thermostat that keeps to a lowest and a highest temperature has no single one to set
	rangeOf: ({supported_features: features, min_temp: from, max_temp: to, target_temp_step: step, target_temp_low: lowest}, unit) =>
		features & 1 && typeof lowest !== "number" ? {from, to, step: step || (unit === "°F" ? 1 : 0.5), unit} : null,
	valueOf: ({attributes}) => attributes.temperature,
}
const number = {
	service: "set_value",
	field: "value",
	isState: true,
	rangeOf: ({mode, min: from, max: to, step, unit_of_measurement: unit = ""}) => {
		const mostSteps = 256

		return mode === "slider" || (mode === "auto" && (to - from) / step <= mostSteps) ? {from, to, step, unit} : null
	},
	valueOf: ({state}) => Number(state),
}

/**
 * What the slider of a device sets. ISSTATE means that the level says all there is to say of the state.
 * A lamp remembers its last level, so a drag to nothing keeps it on. Turned off there, it would come back almost dark.
 */
const sliders = {
	light: {
		service: "turn_on",
		field: "brightness_pct",
		isState: true,
		isSwitch: true,
		lowestLevel: 1,
		rangeOf: ({supported_color_modes: modes}) => modes?.some(mode => mode !== "onoff" && mode !== "unknown") ? percent : null,
		valueOf: ({state, attributes}) => state === "on" && attributes.brightness ? Math.max(Math.round(attributes.brightness / 2.55), 1) : null,
	},
	fan: {
		service: "set_percentage",
		field: "percentage",
		isState: true,
		isSwitch: true,
		rangeOf: ({supported_features: features, percentage_step: step}) => features & 1 ? Object.assign({}, percent, {step: step || 1}) : null,
		valueOf: ({state, attributes}) => state === "on" && attributes.percentage ? attributes.percentage : null,
	},
	cover: Object.assign({service: "set_cover_position"}, position),
	valve: Object.assign({service: "set_valve_position"}, position),
	media_player: {
		service: "volume_set",
		field: "volume_level",
		rangeOf: ({supported_features: features}) => features & 4 ? percent : null,
		valueOf: ({attributes}) => attributes.volume_level === undefined ? null : Math.round(attributes.volume_level * 100),
		sent: value => value / 100,
	},
	climate: temperature,
	water_heater: temperature,
	humidifier: {
		service: "set_humidity",
		field: "humidity",
		rangeOf: ({min_humidity: from, max_humidity: to, target_humidity_step: step}) => ({from, to, step: step || 1, unit: "%"}),
		valueOf: ({attributes}) => attributes.humidity,
	},
	number,
	input_number: number,
}

export const switchDomains = new Set(["light", "humidifier", "fan", "switch", "input_boolean", "siren"])

/** The states in which Home Assistant shows a device without color, besides "off". */
const quietStates = {
	alarm_control_panel: ["disarmed"],
	binary_sensor: [],
	climate: [],
	cover: ["closed"],
	lawn_mower: ["docked", "paused", "idle"],
	lock: ["locked"],
	media_player: ["standby"],
	vacuum: ["idle", "docked", "paused"],
	valve: ["closed"],
	water_heater: [],
}

export function domainOf(id) {
	return id.slice(0, id.indexOf("."))
}

export function isActive(id, state) {
	const domain = domainOf(id)
	const quiet = quietStates[domain] ?? (switchDomains.has(domain) ? [] : null)

	return quiet !== null && !["off", "unavailable", "unknown", ...quiet].includes(state)
}

function decimalsOf({step, from, decimals}) {
	const written = [step, from].map(number => String(number).split(".")[1]?.length ?? 0)

	return decimals ?? Math.max(...written)
}

/** Tells what the slider of a device sets and where it is, or nothing when it needs none. What a person wishes counts before the home does. */
export function sliderOf(id, state, wish, temperatureUnit) {
	const kind = sliders[domainOf(id)]
	const range = kind && state ? kind.rangeOf(state.attributes, temperatureUnit) : null
	const steps = range ? Math.floor((range.to - range.from) / range.step + 0.001) : 0

	if (steps < 2)
		return null
	const value = wish?.value ?? kind.valueOf(state) ?? null
	const level = value === null ? 0 : Math.round((value - range.from) / range.step)

	return {
		steps, value, from: range.from, step: range.step, unit: range.unit, decimals: decimalsOf(range), isState: kind.isState === true,
		level: Math.min(Math.max(level, 0), steps),
	}
}

export function wishToTurn(id, isOn) {
	return {states: [isOn ? "on" : "off"], order: {domain: domainOf(id), service: isOn ? "turn_on" : "turn_off"}}
}

export function wishForLevel(id, {from, step, decimals}, chosenLevel) {
	const domain = domainOf(id)
	const {service, field, isSwitch, lowestLevel = 0, sent = value => value} = sliders[domain]
	const level = Math.max(chosenLevel, lowestLevel)
	const digits = 10 ** decimals
	const value = Math.floor((from + level * step) * digits + 0.001) / digits

	if (isSwitch && level === 0)
		return wishToTurn(id, false)
	return {states: isSwitch ? ["on"] : null, level, value, order: {domain, service, service_data: {[field]: sent(value)}}}
}

/** A lamp answers with the nearest color that it has, so a wish for a color never is exactly true. */
export function isWishTrue(id, wish, state) {
	return !wish.color && (!wish.states || wish.states.includes(state.state)) && (wish.level === undefined || wish.level === sliderOf(id, state)?.level)
}

const coverIcons = {
	awning: ["mdi:arrow-down", "mdi:arrow-up"],
	curtain: ["mdi:arrow-expand-horizontal", "mdi:arrow-collapse-horizontal"],
	door: ["mdi:door-open", "mdi:door-closed"],
	gate: ["mdi:gate-open", "mdi:gate"],
}

/** The buttons of a cover, a valve or the slats of a blind, by the features that allow them. */
function openingButtons({state, attributes}, [open, close, stop], [openIcon, closeIcon], [openService, closeService, stopService], position) {
	const isSure = attributes.assumed_state !== true
	const isOpen = position === undefined ? state === "open" && !stop : position === 100
	const isClosed = position === undefined ? state === "closed" : position === 0

	return [
		open && {service: openService, icon: openIcon, isDisabled: isSure && (isOpen || state === "opening"), states: ["opening", "open"]},
		stop && {service: stopService, icon: "mdi:stop"},
		close && {service: closeService, icon: closeIcon, isDisabled: isSure && (isClosed || state === "closing"), states: ["closing", "closed"]},
	]
}

/** The start and the way home of a robot. */
function robotButtons(state, workState, [start, pause, dock], [startService, dockService]) {
	return [
		pause && state === workState
			? {service: "pause", icon: "mdi:pause", states: ["paused"]}
			: start && {service: startService, icon: "mdi:play", states: [workState]},
		dock && {service: dockService, icon: "mdi:home-import-outline", isDisabled: state === "docked", states: ["returning", "docked"]},
	]
}

const modeIcons = {
	auto: "mdi:thermostat-auto", heat_cool: "mdi:sun-snowflake-variant", heat: "mdi:fire", cool: "mdi:snowflake",
	dry: "mdi:water-percent", fan_only: "mdi:fan", off: "mdi:power",
}

/** What the buttons of a device ask for. STATES are those that the device goes through because of it, and the first of them shows at once. */
const buttonMakers = {
	climate: ({state, attributes}) => Object.keys(modeIcons).filter(mode => attributes.hvac_modes?.includes(mode)).map(mode => ({
		service: "set_hvac_mode", data: {hvac_mode: mode}, icon: modeIcons[mode], states: [mode], isChosen: state === mode,
		word: `component.climate.entity_component._.state.${mode}`,
	})),
	cover: (state, can) => {
		const {device_class: kind, current_position: position, current_tilt_position: tilt} = state.attributes
		const icons = coverIcons[kind] ?? ["mdi:arrow-up", "mdi:arrow-down"]

		if (can(1) || can(2))
			return openingButtons(state, [can(1), can(2), can(8)], icons, ["open_cover", "close_cover", "stop_cover"], position)
		return openingButtons(state, [can(16), can(32), can(64)], icons, ["open_cover_tilt", "close_cover_tilt", "stop_cover_tilt"], tilt)
	},
	lawn_mower: ({state}, can) => robotButtons(state, "mowing", [can(1), can(2), can(4)], ["start_mowing", "dock"]),
	lock: ({state}) => [
		{service: "lock", icon: "mdi:lock", isDisabled: state === "locked", states: ["locking", "locked"]},
		{service: "unlock", icon: "mdi:lock-open-variant", isDisabled: state === "unlocked", states: ["unlocking", "unlocked"]},
	],
	media_player: ({state, attributes}, can) => {
		const isPlaying = state === "playing"
		const isDisabled = !attributes.assumed_state && !isPlaying && state !== "paused"

		if (["off", "standby"].includes(state) && !attributes.assumed_state)
			return [can(128) && {service: "turn_on", icon: "mdi:power"}]
		return [
			can(256) && {service: "turn_off", icon: "mdi:power", states: ["off"]},
			can(16) && {service: "media_previous_track", icon: "mdi:skip-previous", isDisabled},
			isPlaying && can(1) && {service: "media_pause", icon: "mdi:pause", states: ["paused"]},
			isPlaying && !can(1) && can(4096) && {service: "media_stop", icon: "mdi:stop", states: ["idle"]},
			!isPlaying && can(16384) && {service: "media_play", icon: "mdi:play", states: ["playing"]},
			can(32) && {service: "media_next_track", icon: "mdi:skip-next", isDisabled},
		]
	},
	vacuum: ({state}, can) => robotButtons(state, "cleaning", [can(8192), can(4), can(16)], ["start", "return_to_base"]),
	valve: (state, can) => openingButtons(state, [can(1), can(2), can(8)], ["mdi:valve-open", "mdi:valve-closed"],
		["open_valve", "close_valve", "stop_valve"], state.attributes.current_position),
}

/** The kinds of devices whose buttons need words of the home. */
export const buttonDomains = Object.keys(buttonMakers)

export function buttonsOf(id, state) {
	const domain = domainOf(id)
	const can = feature => (state.attributes.supported_features & feature) !== 0

	const buttons = domain in buttonMakers ? buttonMakers[domain](state, can) : []

	return buttons.filter(button => button)
		.map(button => Object.assign({word: `component.${domain}.services.${button.service}.name`, isDisabled: false, isChosen: false}, button))
}

export function wishToPress(id, {service, data = {}, states = null}) {
	return {states, order: {domain: domainOf(id), service, service_data: data}}
}
