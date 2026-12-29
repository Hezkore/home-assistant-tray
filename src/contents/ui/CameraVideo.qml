import QtMultimedia

/** The live video of a camera. In a file of its own, since QtMultimedia is a package that a system can lack. */
VideoOutput {
	id: video

	/** The addresses to try, the best one first. */
	property var addresses: []
	property bool isMuted: true
	readonly property bool hasSound: player.hasAudio
	readonly property size videoSize: Qt.size(sourceRect.width, sourceRect.height)
	readonly property bool isPlaying: player.playing && videoSize.width > 0

	signal failed()

	function tryNext(): void {
		if (addresses.length > 1)
			addresses = addresses.slice(1)
		else
			failed()
	}

	fillMode: VideoOutput.PreserveAspectFit

	MediaPlayer {
		id: player
		source: video.addresses[0] ?? ""
		videoOutput: video
		audioOutput: AudioOutput {
			muted: video.isMuted
		}
		autoPlay: true
		onErrorOccurred: video.tryNext()
		onMediaStatusChanged: {
			if (mediaStatus === MediaPlayer.EndOfMedia)
				video.tryNext()
		}
	}
}
