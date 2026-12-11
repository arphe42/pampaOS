import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam

Scope {
    id: lockRoot
    required property var palette
    property bool locked: false
    property string passwordBuffer: ""
    property string statusText: ""
    property bool authenticating: false

    readonly property color cBg: (palette && palette.bg) ? palette.bg : "#181825"
    readonly property color cSurface: (palette && palette.surface) ? palette.surface : "#1e1e2e"
    readonly property color cChip: (palette && palette.chip) ? palette.chip : "#313244"
    readonly property color cText: (palette && palette.text) ? palette.text : "#cdd6f4"
    readonly property color cMuted: (palette && palette.muted) ? palette.muted : "#a6adc8"
    readonly property color cAccent: (palette && palette.accent) ? palette.accent : "#89b4fa"

    function lock() {
        passwordBuffer = ""
        statusText = ""
        authenticating = false
        locked = true
    }

    function unlock() {
        passwordBuffer = ""
        statusText = ""
        authenticating = false
        locked = false
    }

    PamContext {
        id: pam
        config: "login"

        onPamMessage: {
            if (responseRequired) {
                respond(lockRoot.passwordBuffer)
            }
        }

        onCompleted: result => {
            lockRoot.authenticating = false
            lockRoot.passwordBuffer = ""
            if (typeof pwInput !== "undefined" && pwInput) {
                pwInput.text = ""
            }
            if (result === PamResult.Success) {
                lockRoot.unlock()
            } else {
                lockRoot.statusText = "Mot de passe incorrect"
                if (typeof pwInput !== "undefined" && pwInput) {
                    pwInput.forceActiveFocus()
                }
            }
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: lockRoot.locked

        WlSessionLockSurface {
            id: surface

            Rectangle {
                anchors.fill: parent
                color: lockRoot.cBg
            }

            Rectangle {
                id: bubble
                anchors.centerIn: parent
                width: Math.max(surface.width, surface.height) * 1.2
                height: width
                radius: width / 2
                color: lockRoot.cSurface
                scale: 0.12
                opacity: 0.0

                ParallelAnimation {
                    id: bubbleGrowAnim

                    NumberAnimation {
                        target: bubble
                        property: "scale"
                        from: 0.12
                        to: 1.0
                        duration: 900
                        easing.type: Easing.InOutCubic
                    }

                    NumberAnimation {
                        target: bubble
                        property: "opacity"
                        from: 0.0
                        to: 1.0
                        duration: 450
                        easing.type: Easing.OutCubic
                    }
                }

                SequentialAnimation {
                    id: contentRevealAnim

                    PauseAnimation { duration: 280 }

                    ParallelAnimation {
                        NumberAnimation {
                            target: box
                            property: "opacity"
                            from: 0.0
                            to: 1.0
                            duration: 450
                            easing.type: Easing.OutCubic
                        }

                        NumberAnimation {
                            target: boxSlide
                            property: "y"
                            from: 24
                            to: 0
                            duration: 500
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }

            function triggerLockAnimations() {
                bubbleGrowAnim.stop()
                contentRevealAnim.stop()
                bubble.scale = 0.12
                bubble.opacity = 0.0
                box.opacity = 0.0
                boxSlide.y = 24
                bubbleGrowAnim.restart()
                contentRevealAnim.restart()
                if (typeof pwInput !== "undefined" && pwInput) {
                    pwInput.text = ""
                    pwInput.forceActiveFocus()
                }
            }

            onVisibleChanged: {
                if (visible && lockRoot.locked) {
                    triggerLockAnimations()
                }
            }

            Connections {
                target: lockRoot
                function onLockedChanged() {
                    if (lockRoot.locked && surface.visible) {
                        surface.triggerLockAnimations()
                    }
                }
            }

            ColumnLayout {
                id: box
                anchors.centerIn: parent
                width: 320
                spacing: 12
                opacity: 0.0

                transform: Translate {
                    id: boxSlide
                    y: 24
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatTime(new Date(), "HH:mm")
                    color: lockRoot.cText
                    font.pixelSize: 48
                    font.bold: true

                    Timer {
                        interval: 1000
                        running: lockRoot.locked
                        repeat: true
                        onTriggered: parent.text = Qt.formatTime(new Date(), "HH:mm")
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Session verrouillée — raphaelpc"
                    color: lockRoot.cMuted
                    font.pixelSize: 12
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 40
                    radius: 8
                    color: lockRoot.cSurface
                    border.width: 1
                    border.color: pwInput.activeFocus ? lockRoot.cAccent : lockRoot.cChip

                    TextInput {
                        id: pwInput
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: lockRoot.cText
                        font.pixelSize: 14
                        focus: true
                        enabled: !lockRoot.authenticating

                        onTextEdited: lockRoot.passwordBuffer = text

                        onAccepted: {
                            if (lockRoot.passwordBuffer.length === 0 || lockRoot.authenticating) return
                            lockRoot.authenticating = true
                            lockRoot.statusText = "Vérification..."
                            pam.start()
                        }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: lockRoot.statusText.length > 0
                    text: lockRoot.statusText
                    color: lockRoot.authenticating ? lockRoot.cMuted : "#f38ba8"
                    font.pixelSize: 12
                }
            }
        }
    }
}

