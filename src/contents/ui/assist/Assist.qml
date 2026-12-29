import QtQuick
import org.kde.plasma.plasmoid
import "../connection"

/** Talks with the assistant that the home prefers, by text or by voice, and keeps the conversation. */
Item {
	id: assist

	required property Connection connection

	/** Whether a person can see the conversation, on any page of the popup. */
	required property bool isPopupOpen

	/** The home would cancel an order that is forgotten before its answer. */
	readonly property bool isOver: Plasmoid.configuration.isConversationClearedOnClose && !isPopupOpen && turn === null
	property bool isOpen: false
	readonly property bool isConnected: connection.status === Connection.Status.Connected
	readonly property bool isAvailable: isConnected && pipeline !== null
	readonly property bool canHear: isAvailable && pipeline.stt_engine !== null
	readonly property bool canSpeak: isAvailable && pipeline.tts_engine !== null && speakerFile.status === Component.Ready

	/** Only tells whether the system has QtMultimedia. The speaker itself takes much memory, so it is there only during an answer. */
	readonly property Component speakerFile: Qt.createComponent("Speaker.qml")
	readonly property alias isListening: microphone.isOpen
	readonly property alias messages: messageModel

	/** How loud the microphone hears, from 0 to 1. */
	property real loudness: 0

	/** One question and its answer, until the answer is complete. */
	property var turn: null
	readonly property bool isThinking: turn !== null && !isListening && !hasAnswer
	property bool hasAnswer: false

	readonly property string nothingHeard: i18n("I did not hear anything.")
	property var pipeline: null
	property string conversation

	function load(): void {
		connection.request({type: "assist_pipeline/pipeline/list"}, answer => {
			const {pipelines = [], preferred_pipeline: preferred} = answer.result ?? {}

			pipeline = pipelines.find(({id}) => id === preferred) ?? null
		})
	}

	function ask(text: string): void {
		startTurn()
		addMessage(true, text)
		run({start_stage: "intent", input: {text}, end_stage: "intent"})
	}

	/** Opens a new conversation with a question. */
	function askAnew(text: string): void {
		forget()
		isOpen = true
		ask(text)
	}

	function listen(): void {
		startTurn()
		microphone.open()
	}

	/** Asks what the microphone heard until now. */
	function stopListening(): void {
		const lastPiece = new ArrayBuffer(0)

		closeMicrophone()
		if (!turn.isRunning)
			endTurn()
		else if (turn.pieces)
			turn.pieces.push(lastPiece)
		else
			sendSound(lastPiece)
	}

	function closeMicrophone(): void {
		microphone.close()
		loudness = 0
	}

	function forget(): void {
		endTurn()
		messageModel.clear()
		conversation = ""
	}

	function startTurn(): void {
		endTurn()
		turn = {subscription: 0, isRunning: false, soundChannel: -1, pieces: [], role: "", parts: [], answerRow: -1, hasMore: false}
	}

	function endTurn(): void {
		if (turn?.isRunning)
			connection.unsubscribe(turn.subscription)
		closeMicrophone()
		speaker.active = false
		hasAnswer = false
		turn = null
	}

	function run(request: var): void {
		const thisTurn = turn

		turn.isRunning = true
		turn.subscription = connection.subscribe(
			Object.assign({type: "assist_pipeline/run", conversation_id: conversation || null}, request),
			event => {
				if (thisTurn === turn)
					receive(event)
			},
			answer => {
				if (thisTurn === turn && !answer.success)
					fail(answer.error.message)
			})
	}

	function fail(text: string): void {
		endTurn()
		addMessage(false, text, true)
	}

	function addMessage(isMine: bool, text: string, isProblem = false): void {
		messageModel.append({isMine, text, isProblem})
	}

	/** Speech recognition can write a whole sentence in capitals, and codes such as <|nospeech|> for silence. */
	function readHeard(text: string): string {
		const sentence = text.replace(/<\|.*?\|>/g, "").trim()

		return sentence === sentence.toUpperCase() ? sentence.charAt(0) + sentence.slice(1).toLowerCase() : sentence
	}

	/** The home would answer a silence too, so that question ends here. */
	function showHeard(text: string): void {
		if (text)
			addMessage(true, text)
		else
			fail(nothingHeard)
	}

	/** The first byte says what the sound belongs to. */
	function sendSound(piece: var): void {
		const bytes = new Uint8Array(piece.byteLength + 1)

		bytes[0] = turn.soundChannel
		bytes.set(new Uint8Array(piece), 1)
		connection.sendBytes(bytes.buffer)
	}

	function hear(piece: var): void {
		if (!turn.isRunning)
			run({start_stage: "stt", input: {sample_rate: microphone.sampleRate}, end_stage: canSpeak ? "tts" : "intent"})
		loudness = new Int16Array(piece).reduce((loudest, sample) => Math.max(loudest, Math.abs(sample)), 0) / 32768
		if (turn.pieces)
			turn.pieces.push(piece)
		else
			sendSound(piece)
	}

	function receive({type, data}): void {
		switch (type) {
		case "run-start":
			turn.soundChannel = data.runner_data?.stt_binary_handler_id ?? -1
			break
		case "stt-start":
			turn.pieces.forEach(sendSound)
			turn.pieces = null
			break
		case "stt-vad-start":
			// The first time takes a moment, which nobody notices while they speak
			speaker.active = canSpeak
			break
		case "stt-vad-end":
			closeMicrophone()
			break
		case "stt-end":
			closeMicrophone()
			showHeard(readHeard(data.stt_output.text))
			break
		case "intent-progress":
			if (data.chat_log_delta)
				readAnswer(data.chat_log_delta)
			break
		case "intent-end":
			finishAnswer(data.intent_output)
			break
		case "tts-end":
			turn.isSpeaking = true
			speaker.active = true
			speaker.item.say(connection.currentAddress + data.tts_output.url)
			break
		case "run-end":
			connection.unsubscribe(turn.subscription)
			turn.isRunning = false
			if (!turn.isSpeaking)
				endTurn()
			break
		case "error":
			fail(data.code === "stt-no-text-recognized" ? nothingHeard : data.message)
		}
	}

	/** An answer can have more than one part, such as before and after the assistant looks something up. */
	function readAnswer({role, content}): void {
		if (role) {
			turn.role = role
			turn.parts.push("")
		}
		if (turn.role !== "assistant" || !content)
			return
		turn.parts[turn.parts.length - 1] += content
		showAnswer()
	}

	/** The speech is only the last part of an answer. */
	function finishAnswer({conversation_id: id, continue_conversation: hasMore, response}): void {
		const speech = response.speech.plain?.speech ?? ""

		conversation = id ?? ""
		turn.hasMore = hasMore === true
		if (speech.trim() !== (turn.parts[turn.parts.length - 1] ?? "").trim())
			turn.parts.push(speech)
		showAnswer()
	}

	function showAnswer(): void {
		const text = turn.parts.filter(part => part).join("\n\n")

		if (!text)
			return
		hasAnswer = true
		if (turn.answerRow >= 0) {
			messageModel.setProperty(turn.answerRow, "text", text)
		} else {
			turn.answerRow = messageModel.count
			addMessage(false, text)
		}
	}

	onIsOverChanged: {
		if (isOver)
			forget()
	}
	onIsConnectedChanged: {
		if (isConnected)
			load()
		else if (turn?.isSpeaking)
			endTurn()
		else if (turn)
			fail(i18n("The connection was lost. Ask again."))
	}
	onIsOpenChanged: {
		if (isOpen)
			load()
		else if (isListening)
			endTurn()
	}

	Connections {
		function onHomeForgotten(): void {
			assist.forget()
		}

		target: assist.connection
	}

	ListModel {
		id: messageModel
	}

	Microphone {
		id: microphone
		onHeard: piece => assist.hear(piece)
		onFailed: assist.fail(i18n("The microphone does not work."))
	}

	Loader {
		id: speaker
		active: false
		sourceComponent: assist.speakerFile
	}

	Connections {
		function onFinished(): void {
			const hasMore = assist.turn?.hasMore === true

			assist.endTurn()
			if (hasMore && assist.isOpen)
				assist.listen()
		}

		target: speaker.item
	}
}
