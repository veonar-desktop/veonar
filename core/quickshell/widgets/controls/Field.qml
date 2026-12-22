import QtQuick
import "../../"

// One line to type in.
Rectangle {
    id: field
    property alias text: input.text
    property string placeholder
    signal accepted()
    function focusInput() { input.forceActiveFocus() }
    implicitHeight: 34
    radius: Theme.pillRadius
    color: Theme.bg2
    border.width: 1
    border.color: input.activeFocus ? Theme.green : Theme.bg3

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Theme.fg
        selectionColor: Theme.green
        selectedTextColor: Theme.bg0
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize + 1
        activeFocusOnTab: true
        onAccepted: field.accepted()
    }
    Label {
        anchors.verticalCenter: parent.verticalCenter
        x: 10
        visible: input.text === ""
        text: field.placeholder
        color: Theme.fgDim
    }
}
