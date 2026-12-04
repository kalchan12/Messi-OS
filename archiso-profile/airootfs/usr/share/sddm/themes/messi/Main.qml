import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import SddmComponents 2.0

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#0D1520"

    property string accentColor: config.accentColor ? config.accentColor : "#75AADB"
    property string goldColor: config.goldColor ? config.goldColor : "#F6B40E"

    Image {
        anchors.fill: parent
        source: config.background ? config.background : "background.png"
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }

    Rectangle {
        anchors.fill: parent
        color: "#88091019"
    }

    Column {
        anchors.top: parent.top
        anchors.topMargin: 56
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(new Date(), "hh:mm")
            color: "#FFFFFF"
            font.pixelSize: 64
            font.bold: true

            Timer {
                interval: 15000
                running: true
                repeat: true
                onTriggered: parent.text = Qt.formatTime(new Date(), "hh:mm")
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "MessiOS 10"
            color: root.goldColor
            font.pixelSize: 22
            font.bold: true
            font.letterSpacing: 3
        }
    }

    Rectangle {
        width: 420
        height: 330
        radius: 16
        color: "#CC111B29"
        border.color: root.accentColor
        border.width: 2
        anchors.centerIn: parent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 28
            spacing: 14

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Welcome Back"
                color: "#FFFFFF"
                font.pixelSize: 24
                font.bold: true
            }

            ComboBox {
                id: userBox
                Layout.fillWidth: true
                model: userModel
                textRole: "name"
                currentIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
            }

            TextField {
                id: passwordField
                Layout.fillWidth: true
                placeholderText: "Password"
                echoMode: TextInput.Password
                focus: true
                Keys.onReturnPressed: sddm.login(userBox.currentText, passwordField.text, sessionBox.currentIndex)
                Keys.onEnterPressed: sddm.login(userBox.currentText, passwordField.text, sessionBox.currentIndex)
            }

            ComboBox {
                id: sessionBox
                Layout.fillWidth: true
                model: sessionModel
                textRole: "name"
                currentIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
            }

            Text {
                id: errorLabel
                Layout.alignment: Qt.AlignHCenter
                text: ""
                color: "#FF6B6B"
                font.pixelSize: 13
                visible: text.length > 0
            }

            Button {
                Layout.fillWidth: true
                text: "Sign In"
                onClicked: sddm.login(userBox.currentText, passwordField.text, sessionBox.currentIndex)
            }
        }
    }

    Row {
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.margins: 28
        spacing: 12

        Button {
            text: "Reboot"
            onClicked: sddm.reboot()
        }
        Button {
            text: "Power Off"
            onClicked: sddm.powerOff()
        }
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            errorLabel.text = "Incorrect password — try again";
            passwordField.text = "";
            passwordField.focus = true;
        }
    }
}
