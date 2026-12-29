import QtQuick
import org.kde.plasma.plasma5support as Plasma5Support

/** Runs one of this widget's Python scripts, which answers with JSON. */
Plasma5Support.DataSource {
	id: helper

	required property string script
	readonly property int missingProgramCode: 127

	/** What the script can prove that an asker is this widget by. Not an argument, since other users of the computer can read those. */
	property string secret

	signal answered(var answer)
	signal failed(bool isPythonMissing)

	function quoted(text: string): string {
		return "'" + text.replace(/'/g, "'\\''") + "'"
	}

	function start(...texts): void {
		const path = decodeURIComponent(Qt.resolvedUrl("../../code/" + script).toString().replace("file://", ""))

		stop()
		connectSource(`export SECRET=${quoted(secret)}; exec python3 -I ` + [path, ...texts].map(quoted).join(" "))
	}

	function stop(): void {
		connectedSources = []
	}

	engine: "executable"

	onNewData: (source, data) => {
		const exitCode = data["exit code"]

		disconnectSource(source)
		if (exitCode === 0) {
			answered(JSON.parse(data.stdout))
			return
		}
		console.warn(script, "ended with", exitCode, data.stderr)
		failed(exitCode === missingProgramCode)
	}
}
