import QtQuick
import "../"

// Square icon+label button for LogoutMenu.qml.
Rectangle {
    id: btn
    required property string glyph
    required property string label
    required property color accent
    signal activated()

    width: 150
    height: 150
    radius: 12
    border.width: 2
    border.color: Theme.fgBright
    color: mouse.containsMouse ? btn.accent : Theme.bg1

    Behavior on color { ColorAnimation { duration: Theme.hoverMs } }

    Column {
        anchors.centerIn: parent
        spacing: 12

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: btn.glyph
            font.family: Theme.fontFamily
            font.pixelSize: 48
            color: mouse.containsMouse ? Theme.bg0 : Theme.fgBright
            Behavior on color { ColorAnimation { duration: Theme.hoverMs } }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: btn.label
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.bold: true
            color: mouse.containsMouse ? Theme.bg0 : Theme.fgBright
            Behavior on color { ColorAnimation { duration: Theme.hoverMs } }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.activated()
    }
}
