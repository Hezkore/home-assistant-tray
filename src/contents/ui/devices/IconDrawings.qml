import QtQuick
import "../connection"

/** Keeps the drawings of the icons that show. The whole set has thousands, so it stays on the disk. */
Helper {
	id: icons

	property var drawings: ({})
	/** Never replaced, only changed, since whoever calls drawingOf() follows the properties that it reads. */
	readonly property var missing: new Set()
	property bool isSearching: false

	/** Gives the path of an icon, or an empty one until it is found. */
	function drawingOf(name: string): string {
		if (name && !(name in drawings)) {
			missing.add(name)
			Qt.callLater(find)
		}
		return drawings[name] ?? ""
	}

	function find(): void {
		if (isSearching || missing.size === 0)
			return
		const names = Array.from(missing)

		missing.clear()
		isSearching = true
		start(...names)
	}

	script: "find_icons.py"
	onAnswered: answer => {
		drawings = Object.assign({}, drawings, answer)
		isSearching = false
		// The engine still holds this answer, and would give it again at once
		Qt.callLater(find)
	}
	onFailed: isSearching = false
}
