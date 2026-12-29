/** The color of a lamp, or the warmth of its white. Channels, hues and saturations are as Home Assistant has them, except that a channel goes from 0 to 1. */

const colorModes = ["hs", "xy", "rgb", "rgbw", "rgbww"]

/** How finely a person sets the warmth. */
export const warmthSteps = 100

/** By the formula of Tanner Helland, which Home Assistant uses too. */
export function rgbOfWarmth(kelvin) {
	const heat = kelvin / 100
	const isWarm = heat <= 66
	const blue = heat <= 19 ? 0 : 138.5177312231 * Math.log(heat - 10) - 305.0447927307
	const channels = isWarm
		? [255, 99.4708025861 * Math.log(heat) - 161.1195681661, blue]
		: [329.698727446 * (heat - 60) ** -0.1332047592, 288.1221695283 * (heat - 60) ** -0.0755148492, 255]

	return channels.map(channel => Math.min(Math.max(channel, 0), 255) / 255)
}

export function rgbOfHue(hue, saturation) {
	return [5, 3, 1].map(offset => {
		const position = (offset + hue / 60) % 6

		return 1 - saturation / 100 * Math.min(Math.max(Math.min(position, 4 - position), 0), 1)
	})
}

/** Tells what a person can choose for a lamp, and what it has now. Nothing for a lamp of one color. What a person wishes counts before the home does. */
export function colorOf({state, attributes}, wish) {
	const {
		supported_color_modes: modes = [], color_mode: mode, hs_color: colors, rgb_color: rgb,
		color_temp_kelvin: kelvin, min_color_temp_kelvin: warmest, max_color_temp_kelvin: coldest,
	} = attributes
	const hasHues = modes.some(each => colorModes.includes(each))
	const hasWarmth = modes.includes("color_temp") && warmest < coldest

	if (!hasHues && !hasWarmth)
		return null
	const color = {hasHues, hasWarmth, warmest, coldest, hue: null, saturation: null, warmthLevel: null, rgb: null}

	if (state !== "on")
		return color
	if (wish?.color)
		return Object.assign(color, wish.color)
	if (rgb)
		color.rgb = rgb.map(channel => channel / 255)
	if (colorModes.includes(mode) && colors)
		[color.hue, color.saturation] = colors
	else if (hasWarmth && kelvin)
		color.warmthLevel = Math.round((kelvin - warmest) / (coldest - warmest) * warmthSteps)
	return color
}

function wishFor(color, data) {
	return {states: ["on"], color, order: {domain: "light", service: "turn_on", service_data: data}}
}

export function wishForHue(hue, saturation) {
	return wishFor({hue, saturation, rgb: rgbOfHue(hue, saturation)}, {hs_color: [hue, saturation]})
}

export function wishForWarmth({min_color_temp_kelvin: warmest, max_color_temp_kelvin: coldest}, warmthLevel) {
	const kelvin = Math.round(warmest + (coldest - warmest) * warmthLevel / warmthSteps)

	return wishFor({warmthLevel, rgb: rgbOfWarmth(kelvin)}, {color_temp_kelvin: kelvin})
}
