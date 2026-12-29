/** Where the home gives the pictures of a camera. The token in an address opens this camera alone, and only for some minutes. */

const streamFeature = 2

/** Large enough for the popup on a sharp screen, since a camera itself can give far more. */
export function picturePath(id, {attributes}) {
	return `/api/camera_proxy/${id}?width=1280&height=720&token=${attributes.access_token}`
}

/** A row of still pictures, which every camera has. */
export function plainVideoPath(id, {attributes}) {
	return `/api/camera_proxy_stream/${id}?token=${attributes.access_token}`
}

/** A camera that does not answer has no token. */
export function hasPicture({attributes}) {
	return attributes.access_token !== undefined
}

export function hasStream({attributes}) {
	return (attributes.supported_features & streamFeature) !== 0
}
