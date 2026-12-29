import QtMultimedia

/** In a file of its own, since QtMultimedia is a package that a system can lack. */
MediaPlayer {
	id: speaker

	signal finished()

	function say(address: string): void {
		source = address
		play()
	}

	audioOutput: AudioOutput {}
	onMediaStatusChanged: {
		if (mediaStatus === MediaPlayer.EndOfMedia)
			finished()
	}
	onErrorOccurred: finished()
}
