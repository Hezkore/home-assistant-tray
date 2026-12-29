import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import "assist"

/** The conversation with the assistant of the home, and the field to write or speak in. */
ColumnLayout {
	id: assistScreen

	required property Assist assist

	signal closed()

	function send(): void {
		const text = field.text.trim()

		if (!text)
			return
		field.clear()
		assist.ask(text)
	}

	spacing: 0
	onVisibleChanged: {
		if (visible)
			field.forceActiveFocus()
	}

	RowLayout {
		Layout.margins: Kirigami.Units.smallSpacing * 2
		Layout.bottomMargin: 0
		spacing: Kirigami.Units.smallSpacing

		HeadingRow {
			Layout.fillWidth: true
			focusPolicy: Qt.NoFocus
			leadingIcon: mirrored ? "go-next" : "go-previous"
			name: i18n("Assist")
			Accessible.name: i18n("Back")
			onClicked: assistScreen.closed()
		}

		PlasmaComponents.ToolButton {
			visible: messageList.count > 0
			icon.name: "edit-clear-history"
			text: i18nc("@action:button Clear the conversation", "Clear")
			onClicked: assistScreen.assist.forget()
		}
	}

	PlasmaComponents.ScrollView {
		Layout.fillWidth: true
		Layout.fillHeight: true
		contentWidth: availableWidth - messageList.leftMargin - messageList.rightMargin
		PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff

		contentItem: ListView {
			id: messageList

			readonly property int bubblePadding: Kirigami.Units.largeSpacing

			clip: true
			model: assistScreen.assist.messages
			boundsBehavior: Flickable.StopAtBounds
			topMargin: Kirigami.Units.smallSpacing * 2
			bottomMargin: topMargin
			leftMargin: topMargin
			rightMargin: topMargin
			spacing: Kirigami.Units.smallSpacing * 2
			// An answer grows while it comes
			onContentHeightChanged: positionViewAtEnd()

			delegate: Item {
				id: message

				required property bool isMine
				required property bool isProblem
				required property string text

				width: messageList.width - messageList.leftMargin - messageList.rightMargin
				implicitHeight: bubble.height

				Rectangle {
					id: bubble
					x: message.isMine === (Application.layoutDirection === Qt.LeftToRight) ? message.width - width : 0
					width: Math.min(label.implicitWidth + messageList.bubblePadding * 2, message.width * 0.85)
					height: label.height + messageList.bubblePadding * 2
					radius: Kirigami.Units.cornerRadius
					color: {
						if (message.isProblem)
							return Kirigami.Theme.negativeBackgroundColor
						return message.isMine ? Qt.alpha(Kirigami.Theme.highlightColor, 0.3) : Qt.alpha(Kirigami.Theme.textColor, 0.1)
					}

					Kirigami.SelectableLabel {
						id: label
						x: messageList.bubblePadding
						y: messageList.bubblePadding
						width: bubble.width - messageList.bubblePadding * 2
						// An invisible space ends each tag and picture, since an answer must not load anything from the internet
						text: message.isMine ? message.text : message.text.replace(/<|!(?=\[)/g, "$&\u200b")
						textFormat: message.isMine ? TextEdit.PlainText : TextEdit.MarkdownText
						wrapMode: TextEdit.Wrap
					}
				}
			}

			footer: Item {
				implicitHeight: visible ? busy.implicitHeight + messageList.spacing : 0
				visible: assistScreen.assist.isThinking

				PlasmaComponents.BusyIndicator {
					id: busy
					y: messageList.spacing
					implicitWidth: Kirigami.Units.iconSizes.medium
					implicitHeight: implicitWidth
				}
			}

			PlasmaExtras.PlaceholderMessage {
				anchors.centerIn: parent
				width: parent.width - Kirigami.Units.gridUnit * 4
				visible: messageList.count === 0 && assistScreen.assist.turn === null
				iconName: "dialog-messages"
				text: i18n("How can I help?")
			}
		}
	}

	PlasmaExtras.PlasmoidHeading {
		Layout.fillWidth: true
		position: PlasmaComponents.ToolBar.Footer
		bottomPadding: Kirigami.Units.smallSpacing
		leftPadding: Kirigami.Units.smallSpacing
		rightPadding: Kirigami.Units.smallSpacing

		contentItem: RowLayout {
			spacing: Kirigami.Units.smallSpacing

			PlasmaComponents.TextField {
				id: field
				Layout.fillWidth: true
				focus: true
				placeholderText: assistScreen.assist.isListening ? i18n("Listening...") : i18n("Type a message...")
				onAccepted: assistScreen.send()
			}

			PlasmaComponents.ToolButton {
				id: speakButton

				readonly property bool isListening: assistScreen.assist.isListening

				visible: assistScreen.assist.canHear
				icon.name: "microphone-sensitivity-high-symbolic"
				display: PlasmaComponents.AbstractButton.IconOnly
				text: isListening ? i18n("Stop listening") : i18n("Speak")
				down: isListening ? true : undefined
				onClicked: isListening ? assistScreen.assist.stopListening() : assistScreen.assist.listen()

				PlasmaComponents.ToolTip {
					text: speakButton.text
				}

				// Shows that the microphone hears something
				Rectangle {
					z: -1
					anchors.centerIn: parent
					width: parent.width
					height: width
					radius: width / 2
					visible: speakButton.isListening
					color: Kirigami.Theme.highlightColor
					opacity: 0.4
					scale: 0.6 + Math.sqrt(assistScreen.assist.loudness)

					Behavior on scale {
						NumberAnimation {
							duration: Kirigami.Units.shortDuration
							easing.type: Easing.OutQuad
						}
					}
				}
			}

			PlasmaComponents.ToolButton {
				icon.name: "document-send"
				display: PlasmaComponents.AbstractButton.IconOnly
				enabled: field.text.trim() !== ""
				text: i18n("Send")
				onClicked: assistScreen.send()

				PlasmaComponents.ToolTip {
					text: parent.text
				}
			}
		}
	}
}
