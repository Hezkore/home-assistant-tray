/** Which devices each tab beside the rooms has, the same as the summaries on the first page of Home Assistant. */

const every = () => true
const oneOf = (...kinds) => kind => kinds.includes(kind)

/** By the domain of a device, and by its device class where only some of them belong. */
const contents = {
	lights: {light: every},
	climate: {
		climate: every, humidifier: every, fan: every, water_heater: every,
		cover: oneOf("awning", "blind", "curtain", "shade", "shutter", "window", undefined),
		binary_sensor: oneOf("window"),
	},
	security: {
		alarm_control_panel: every, camera: every, lock: every,
		cover: oneOf("door", "garage", "gate", "window"),
		binary_sensor: oneOf(
			"lock", "door", "window", "garage_door", "opening", "carbon_monoxide", "gas", "glass_break", "moisture", "safety", "smoke", "tamper"),
	},
	media: {media_player: every},
}
export const allTabs = ["home", ...Object.keys(contents)]

export function tabsOf(domain, deviceClass) {
	return Object.keys(contents).filter(tab => domain in contents[tab] && contents[tab][domain](deviceClass))
}
